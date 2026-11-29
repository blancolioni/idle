with Idle.Diagnostics;
with Idle.Hierarchy;
with Idle.Names;

package body Idle.Units is

   use type Idle.Syntax.Type_Kind;
   use type Idle.Syntax.Value_Kind;

   Unit_Name     : constant String := "unit";
   Prefixes_Name : constant String := "prefixes";
   Epoch_Name    : constant String := "epoch";

   function Is_Integer_Type
     (Owner : Idle.Syntax.Interface_Declaration;
      Item  : Idle.Syntax.Type_Declaration)
      return Boolean;
   --  True if Item, declared by Owner, is a range type, or derived,
   --  through any number of derived types, from a range type or a
   --  predefined integer type.

   function Is_Epoch (Text : String) return Boolean;
   --  True if Text is a date and time in UTC, as YYYY-MM-DDTHH:MM:SSZ.

   function Own_Unit (Item : Idle.Syntax.Type_Declaration) return Unit_Info;
   --  The unit that Item's own aspects give it, which is No_Unit if it
   --  gives none.

   -----------
   -- Check --
   -----------

   procedure Check
     (Owner : Idle.Syntax.Interface_Declaration;
      Item  : Idle.Syntax.Type_Declaration;
      OK    : in out Boolean)
   is
      File_Name : constant String := To_String (Owner.File_Name);

      procedure Error
        (Position : Idle.Syntax.Source_Position;
         Message  : String);

      -----------
      -- Error --
      -----------

      procedure Error
        (Position : Idle.Syntax.Source_Position;
         Message  : String)
      is
      begin
         Idle.Diagnostics.Error
           (File_Name, Position.Line, Position.Column, Message);
         OK := False;
      end Error;

      Seen_Unit     : Boolean := False;
      Seen_Prefixes : Boolean := False;
      Seen_Epoch    : Boolean := False;
      First         : Idle.Syntax.Source_Position;

   begin
      if Item.Aspects.Is_Empty then
         return;
      end if;

      First := Item.Aspects.First_Element.Position;

      for Aspect of Item.Aspects loop
         declare
            Name  : constant String :=
              Idle.Names.Key (To_String (Aspect.Name));
            Value : constant String := To_String (Aspect.Value.Text);

            procedure Once (Seen : in out Boolean);
            --  Report a second Name.

            ----------
            -- Once --
            ----------

            procedure Once (Seen : in out Boolean) is
            begin
               if Seen then
                  Error (Aspect.Position,
                         "aspect " & To_String (Aspect.Name)
                         & " is given twice");
               end if;
               Seen := True;
            end Once;

         begin
            if Name = Unit_Name then
               Once (Seen_Unit);
               if Aspect.Value.Kind /= Idle.Syntax.String_Value then
                  Error (Aspect.Value.Position,
                         "a unit is a string, such as ""B"" or ""ns""");
               elsif Value = "" then
                  Error (Aspect.Value.Position, "a unit can't be empty");
               elsif Value'Length > 15 then
                  Error (Aspect.Value.Position,
                         "a unit is at most 15 bytes long");
               elsif (for some Ch of Value =>
                        Character'Pos (Ch) <= 32 or else Ch = '"')
               then
                  Error (Aspect.Value.Position,
                         "a unit has no spaces, quotes or control"
                         & " characters");
               end if;

            elsif Name = Prefixes_Name then
               Once (Seen_Prefixes);
               if Aspect.Value.Kind /= Idle.Syntax.Name_Value
                 or else Idle.Names.Key (Value) not in "decimal" | "binary"
               then
                  Error (Aspect.Value.Position,
                         "Prefixes is Decimal or Binary");
               end if;

            elsif Name = Epoch_Name then
               Once (Seen_Epoch);
               if Aspect.Value.Kind /= Idle.Syntax.String_Value
                 or else not Is_Epoch (Value)
               then
                  Error (Aspect.Value.Position,
                         "an epoch is a date and time in UTC, as"
                         & " ""1970-01-01T00:00:00Z""");
               end if;

            else
               Error (Aspect.Position,
                      "unknown aspect " & To_String (Aspect.Name)
                      & "; the aspects of a type are Unit, Prefixes"
                      & " and Epoch");
            end if;
         end;
      end loop;

      if (Seen_Prefixes or else Seen_Epoch) and then not Seen_Unit then
         Error (First, "Prefixes and Epoch need a Unit");
      end if;

      if (Seen_Unit or else Seen_Prefixes or else Seen_Epoch)
        and then not Is_Integer_Type (Owner, Item)
      then
         Error (First,
                "only an integer type has a unit: a range, or a type"
                & " derived from an integer type");
      end if;
   end Check;

   --------------
   -- Is_Epoch --
   --------------

   function Is_Epoch (Text : String) return Boolean is

      function Digits_At (From, Count : Positive) return Boolean
      is (Text'First + From + Count - 2 <= Text'Last
          and then (for all Index in Text'First + From - 1
                                     .. Text'First + From + Count - 2 =>
                      Text (Index) in '0' .. '9'));
      --  True if Text has Count digits from its From'th character.

      function Number (From, Count : Positive) return Natural
      is (Natural'Value
            (Text (Text'First + From - 1 .. Text'First + From + Count - 2)));

      function At_Is (Index : Positive; Ch : Character) return Boolean
      is (Text (Text'First + Index - 1) = Ch);

   begin
      return Text'Length = 20
        and then Digits_At (1, 4) and then At_Is (5, '-')
        and then Digits_At (6, 2) and then At_Is (8, '-')
        and then Digits_At (9, 2) and then At_Is (11, 'T')
        and then Digits_At (12, 2) and then At_Is (14, ':')
        and then Digits_At (15, 2) and then At_Is (17, ':')
        and then Digits_At (18, 2) and then At_Is (20, 'Z')
        and then Number (6, 2) in 1 .. 12
        and then Number (9, 2) in 1 .. 31
        and then Number (12, 2) <= 23
        and then Number (15, 2) <= 59
        and then Number (18, 2) <= 59;
   end Is_Epoch;

   ---------------------
   -- Is_Integer_Type --
   ---------------------

   function Is_Integer_Type
     (Owner : Idle.Syntax.Interface_Declaration;
      Item  : Idle.Syntax.Type_Declaration)
      return Boolean
   is
   begin
      case Item.Kind is
         when Idle.Syntax.Range_Type =>
            return True;
         when Idle.Syntax.Enumeration_Type | Idle.Syntax.Record_Type =>
            return False;
         when Idle.Syntax.Derived_Type =>
            declare
               Parent    : constant String := To_String (Item.Parent.Name);
               Declaring : Idle.Syntax.Interface_Declaration;
               Found     : Idle.Syntax.Type_Declaration;
            begin
               if Item.Parent.Is_Interface then
                  return False;
               elsif Idle.Hierarchy.Find_Type
                       (Owner, Parent, Declaring, Found)
               then
                  return Is_Integer_Type (Declaring, Found);
               else
                  return Idle.Names.Key (Parent) in
                    "word" | "word_8" | "word_16" | "word_32" | "word_64"
                    | "natural" | "positive" | "integer_32" | "integer_64"
                    | "storage_count" | "storage_offset";
               end if;
            end;
      end case;
   end Is_Integer_Type;

   --------------
   -- Own_Unit --
   --------------

   function Own_Unit (Item : Idle.Syntax.Type_Declaration) return Unit_Info
   is
      Result : Unit_Info;
   begin
      for Aspect of Item.Aspects loop
         declare
            Name  : constant String :=
              Idle.Names.Key (To_String (Aspect.Name));
            Value : constant String := To_String (Aspect.Value.Text);
         begin
            if Name = Unit_Name then
               Result.Symbol := To_Unbounded_String (Value);
            elsif Name = Prefixes_Name then
               Result.Prefixes :=
                 (if Idle.Names.Key (Value) = "binary"
                  then Binary else Decimal);
            elsif Name = Epoch_Name then
               Result.Epoch := To_Unbounded_String (Value);
            end if;
         end;
      end loop;

      if Result.Symbol = Null_Unbounded_String then
         return No_Unit;
      elsif Result.Prefixes = No_Prefixes then
         Result.Prefixes := Decimal;
      end if;
      return Result;
   end Own_Unit;

   -------------
   -- Unit_Of --
   -------------

   function Unit_Of
     (Owner     : Idle.Syntax.Interface_Declaration;
      Reference : Idle.Syntax.Type_Reference)
      return Unit_Info
   is
      Declaring : Idle.Syntax.Interface_Declaration;
      Found     : Idle.Syntax.Type_Declaration;
   begin
      if Reference.Is_Interface
        or else not Idle.Hierarchy.Find_Type
                      (Owner, To_String (Reference.Name), Declaring, Found)
      then
         return No_Unit;
      elsif not Found.Aspects.Is_Empty then
         return Own_Unit (Found);
      elsif Found.Kind = Idle.Syntax.Derived_Type then
         return Unit_Of (Declaring, Found.Parent);
      else
         return No_Unit;
      end if;
   end Unit_Of;

end Idle.Units;
