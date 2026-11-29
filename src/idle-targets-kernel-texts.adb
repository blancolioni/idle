with Ada.Strings.Unbounded;

with Idle.Hierarchy;
with Idle.Names;
with Idle.Targets.Kernel.Types;
with Idle.Units;

package body Idle.Targets.Kernel.Texts is

   use Ada.Strings.Unbounded;
   use type Idle.Syntax.Type_Kind;
   use type Idle.Units.Unit_Info;
   use type Syn.Node_Array;

   Lists_Text   : constant String := "Rose.Lists.Text";
   Lists_Values : constant String := "Rose.Lists.Values";
   Format_Error : constant String := "Rose.Lists.Format_Error";

   function Reference
     (Item : Idle.Syntax.Type_Declaration)
      return Idle.Syntax.Type_Reference
   is ((Name => Item.Name, Is_Interface => False));

   function Type_Name (Item : Idle.Syntax.Type_Declaration) return String
   is (Idle.Names.Ada_Name (To_String (Item.Name)));

   function Image_Spec
     (F         : in out Syn.Factory.Factory;
      Type_Name : String)
      return not null Syn.Node_Access
   is (F.New_Function
         ("Image", F.New_Name ("String"),
          [F.New_Parameter ("Item", F.New_Name (Type_Name))]));

   function Value_Spec
     (F         : in out Syn.Factory.Factory;
      Type_Name : String)
      return not null Syn.Node_Access
   is (F.New_Function
         ("Value", F.New_Name (Type_Name),
          [F.New_Parameter ("Text", F.New_Name ("String"))]));

   function Text_Node
     (F    : in out Syn.Factory.Factory;
      Text : String)
      return not null Syn.Node_Access;
   --  Text as a string literal, or, if it is long, as literals of words
   --  joined by "&", so that the generated line fits.

   function Literals (Item : Idle.Syntax.Type_Declaration) return String;
   --  The literals of Item, an enumeration, in lower case, separated by
   --  spaces.

   function Local_Name
     (Owner : Idle.Syntax.Interface_Declaration;
      Name  : String)
      return String;
   --  Name, a full Ada name, without the package of Owner if it is
   --  declared there.

   procedure Record_Defaults
     (F         : in out Syn.Factory.Factory;
      Owner     : Idle.Syntax.Interface_Declaration;
      Declaring : Idle.Syntax.Interface_Declaration;
      Item      : Idle.Syntax.Type_Declaration;
      Object    : String;
      Prefix    : String;
      Settings  : in out Support.Node_List;
      Required  : in out Unbounded_String);
   --  For Item, a record declared by Declaring, whose value is Object in
   --  the body of Owner's package: an assignment to Settings for each
   --  field without a default whose Ada default isn't a value (a number,
   --  an enumeration or a Boolean), so that the record can be encoded;
   --  and the name of each field without a default, after Prefix and
   --  followed by a space, to Required. A record field is followed into.

   ----------------
   -- Add_Bodies --
   ----------------

   procedure Add_Bodies
     (F            : in out Syn.Factory.Factory;
      Owner        : Idle.Syntax.Interface_Declaration;
      Spec_Context : Support.Context_List;
      Context      : in out Support.Context_List;
      Add          : not null access procedure
                       (Key  : String;
                        Item : not null Syn.Node_Access))
   is
      procedure Need (Unit : String);
      --  Add Unit to Context, unless the spec names it.

      ----------
      -- Need --
      ----------

      procedure Need (Unit : String) is
      begin
         if not Spec_Context.Contains (Unit) then
            Context.Add (Unit);
         end if;
      end Need;

      function Name (Text : String) return not null Syn.Node_Access
      is (F.New_Name (Text));

      function Call
        (Prefix    : String;
         Arguments : Syn.Node_Array)
         return not null Syn.Node_Access
      is (F.New_Call (Prefix, Arguments));

      function Words (Text : String) return not null Syn.Node_Access
      is (Text_Node (F, Text));
      --  Text as one or more string literals.

      function Range_Handler
        (Message : String)
         return not null Syn.Node_Access
      is (F.New_Handler
            (Statements =>
               [F.New_Raise (Name (Format_Error),
                             F.New_String_Literal (Message))],
             Exceptions => [Name ("Constraint_Error")]));
      --  when Constraint_Error => raise Format_Error with Message;

   begin
      for Item of Owner.Types loop
         if Is_Text_Type (Owner, Item) then
            declare
               T : constant String := Type_Name (Item);
            begin
               case Item.Kind is
                  when Idle.Syntax.Record_Type =>
                     Need (Lists_Text);
                     declare
                        Settings : Support.Node_List;
                        Required : Unbounded_String;
                     begin
                        Record_Defaults
                          (F, Owner, Owner, Item, "Defaults", "",
                           Settings, Required);

                        Add ("Image",
                             F.New_Expression_Function
                               (Image_Spec (F, T),
                                Call (Lists_Text & ".Image",
                                      [Name (T & "_Fields"),
                                       Call ("Encode", [Name ("Item")])])));

                        Add ("Value",
                             F.New_Subprogram_Body
                               (Specification => Value_Spec (F, T),
                                Declarations  =>
                                  [(if Settings.To_Array'Length = 0
                                    then F.New_Object
                                           ("Defaults", Name (T),
                                            F.New_Raw ("(others => <>)"),
                                            Is_Constant => True)
                                    else F.New_Object
                                           ("Defaults", Name (T)))],
                                Statements    =>
                                  Settings.To_Array
                                  & [F.New_Return
                                       (Call
                                          ("Decode",
                                           [Call
                                              (Lists_Text & ".Value",
                                               [Name (T & "_Fields"),
                                                Name ("Text"),
                                                Call ("Encode",
                                                      [Name ("Defaults")]),
                                                Words
                                                  (To_String (Required))])]))],
                                Handlers      =>
                                  [Range_Handler
                                     ("a field is out of range")]));
                     end;

                  when Idle.Syntax.Enumeration_Type =>
                     Need (Lists_Values);
                     Add ("Image",
                          F.New_Expression_Function
                            (Image_Spec (F, T),
                             Call (Lists_Values & ".Literal_Image",
                                   [Call (T & "'Pos", [Name ("Item")]),
                                    Words (Literals (Item))])));
                     Add ("Value",
                          F.New_Expression_Function
                            (Value_Spec (F, T),
                             Call (T & "'Val",
                                   [Call (Lists_Values & ".Literal_Position",
                                          [Name ("Text"),
                                           Words (Literals (Item))])])));

                  when Idle.Syntax.Range_Type | Idle.Syntax.Derived_Type =>
                     Need (Lists_Values);
                     Need ("Interfaces");
                     declare
                        Info   : constant Types.Type_Info :=
                          Types.Resolve (Owner, Reference (Item),
                                         User => True);
                        Signed : constant Boolean :=
                          Types."=" (Info.Encoding, Types.Signed)
                          or else Info.Signed_Root;
                        Number : constant String :=
                          (if Signed
                           then "Standard.Interfaces.Integer_64"
                           else "Standard.Interfaces.Unsigned_64");
                        Kind   : constant String :=
                          (if Signed then "Signed" else "Unsigned");
                     begin
                        Add ("Image",
                             F.New_Expression_Function
                               (Image_Spec (F, T),
                                Call (Lists_Values & "." & Kind & "_Image",
                                      [Call (Number, [Name ("Item")])])));
                        Add ("Value",
                             F.New_Subprogram_Body
                               (Specification => Value_Spec (F, T),
                                Statements    =>
                                  [F.New_Return
                                     (Call
                                        (T,
                                         [Call (Lists_Values & "." & Kind
                                                & "_Value",
                                                [Name ("Text")])]))],
                                Handlers      =>
                                  [Range_Handler
                                     ("a number is out of range")]));
                     end;
               end case;
            end;
         end if;
      end loop;
   end Add_Bodies;

   ------------------
   -- Declarations --
   ------------------

   function Declarations
     (F     : in out Syn.Factory.Factory;
      Owner : Idle.Syntax.Interface_Declaration)
      return Syn.Node_Array
   is
      Result : Support.Node_List;
   begin
      for Item of Owner.Types loop
         if Is_Text_Type (Owner, Item) then
            Result.Append (Image_Spec (F, Type_Name (Item)));
            Result.Append (Value_Spec (F, Type_Name (Item)));
         end if;
      end loop;
      return Result.To_Array;
   end Declarations;

   ------------------
   -- Is_Text_Type --
   ------------------

   function Is_Text_Type
     (Owner : Idle.Syntax.Interface_Declaration;
      Item  : Idle.Syntax.Type_Declaration)
      return Boolean
   is
   begin
      case Item.Kind is
         when Idle.Syntax.Record_Type | Idle.Syntax.Enumeration_Type =>
            return True;
         when Idle.Syntax.Range_Type | Idle.Syntax.Derived_Type =>
            return Idle.Units.Unit_Of (Owner, Reference (Item))
              /= Idle.Units.No_Unit;
      end case;
   end Is_Text_Type;

   --------------
   -- Literals --
   --------------

   function Literals (Item : Idle.Syntax.Type_Declaration) return String is
      Result : Unbounded_String;
   begin
      for Literal of Item.Literals loop
         if Length (Result) > 0 then
            Append (Result, " ");
         end if;
         Append (Result, Idle.Names.Key (Literal));
      end loop;
      return To_String (Result);
   end Literals;

   ----------------
   -- Local_Name --
   ----------------

   function Local_Name
     (Owner : Idle.Syntax.Interface_Declaration;
      Name  : String)
      return String
   is
      Prefix : constant String :=
        "Rose.Interfaces." & Idle.Names.Ada_Name (To_String (Owner.Name))
        & ".";
   begin
      if Name'Length > Prefix'Length
        and then Name (Name'First .. Name'First + Prefix'Length - 1)
                   = Prefix
      then
         return Name (Name'First + Prefix'Length .. Name'Last);
      else
         return Name;
      end if;
   end Local_Name;

   ---------------------
   -- Record_Defaults --
   ---------------------

   procedure Record_Defaults
     (F         : in out Syn.Factory.Factory;
      Owner     : Idle.Syntax.Interface_Declaration;
      Declaring : Idle.Syntax.Interface_Declaration;
      Item      : Idle.Syntax.Type_Declaration;
      Object    : String;
      Prefix    : String;
      Settings  : in out Support.Node_List;
      Required  : in out Unbounded_String)
   is
   begin
      for Field of Item.Fields loop
         declare
            Info       : constant Types.Type_Info :=
              Types.Resolve (Declaring, Field.Of_Type, User => True);
            Field_Name : constant String :=
              Object & "." & Idle.Names.Ada_Name (To_String (Field.Name));
            Key        : constant String :=
              Prefix & Idle.Names.Key (To_String (Field.Name));
         begin
            if not Idle.Hierarchy.Has_Default (Declaring, Field) then
               Append (Required, Key & " ");
            end if;

            case Info.Category is
               when Types.Record_Value =>
                  declare
                     Inner_Owner : Idle.Syntax.Interface_Declaration;
                     Inner       : Idle.Syntax.Type_Declaration;
                  begin
                     if Idle.Hierarchy.Find_Type
                          (Declaring, To_String (Field.Of_Type.Name),
                           Inner_Owner, Inner)
                     then
                        Record_Defaults
                          (F, Owner, Inner_Owner, Inner, Field_Name,
                           Key & ".", Settings, Required);
                     end if;
                  end;
               when Types.Word_Value | Types.Double_Word_Value =>
                  if not Field.Has_Default then
                     Settings.Append
                       (F.New_Assignment
                          (F.New_Name (Field_Name),
                           (if Types."=" (Info.Encoding, Types.Boolean_Word)
                            then F.New_Name ("False")
                            else F.New_Attribute
                                   (F.New_Name
                                      (Local_Name
                                         (Owner, To_String (Info.Ada_Name))),
                                    "First"))));
                  end if;
               when others =>
                  null;
            end case;
         end;
      end loop;
   end Record_Defaults;

   ---------------
   -- Text_Node --
   ---------------

   function Text_Node
     (F    : in out Syn.Factory.Factory;
      Text : String)
      return not null Syn.Node_Access
   is
      Width : constant := 40;
      Parts : Support.Node_List;
      First : Positive := Text'First;
   begin
      if Text'Length <= Width then
         return F.New_String_Literal (Text);
      end if;

      --  Break after a space, at most Width characters on.

      while First <= Text'Last loop
         declare
            Last : Natural := Natural'Min (First + Width - 1, Text'Last);
         begin
            if Last < Text'Last then
               while Last > First and then Text (Last) /= ' ' loop
                  Last := Last - 1;
               end loop;
               if Last = First then
                  Last := Natural'Min (First + Width - 1, Text'Last);
               end if;
            end if;
            Parts.Append (F.New_String_Literal (Text (First .. Last)));
            First := Last + 1;
         end;
      end loop;
      return F.New_Concatenation (Parts.To_Array);
   end Text_Node;

end Idle.Targets.Kernel.Texts;
