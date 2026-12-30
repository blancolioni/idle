with Ada.Characters.Handling;
with Ada.Strings.Fixed;

with Idle.Diagnostics;
with Idle.Hierarchy;
with Idle.Literals;
with Idle.Names;

package body Idle.Commands is

   use type Idle.Syntax.Value_Kind;

   function Same (Left, Right : String) return Boolean
   is (Idle.Names.Key (Left) = Idle.Names.Key (Right));

   function Is_One_Of (Name : String; Names : String) return Boolean;
   --  True if Name is one of the space-separated names in Names, without
   --  regard to case.

   ------------
   -- Aspect --
   ------------

   function Aspect
     (Aspects : Idle.Syntax.Aspect_Vectors.Vector;
      Name    : String;
      Default : String := "")
      return String
   is
   begin
      for Item of Aspects loop
         if Same (To_String (Item.Name), Name) then
            return To_String (Item.Value.Text);
         end if;
      end loop;
      return Default;
   end Aspect;

   -----------
   -- Check --
   -----------

   function Check (Item : Idle.Syntax.Interface_Declaration) return Boolean
   is
      use all type Idle.Syntax.Unit_Kind;

      Errors_Before : constant Natural := Idle.Diagnostics.Error_Count;
      File_Name     : constant String := To_String (Item.File_Name);

      procedure Error
        (Position : Idle.Syntax.Source_Position;
         Message  : String);

      procedure Check_Aspects
        (Aspects : Idle.Syntax.Aspect_Vectors.Vector;
         Strings : String;
         Names   : String;
         Flags   : String;
         What    : String);
      --  Report an aspect in Aspects that is not one of the string-valued
      --  aspects Strings, one of Names or one of the Boolean aspects
      --  Flags; a string aspect whose value is not a string; a flag whose
      --  value is not True or False; any other aspect without a value;
      --  and an aspect given twice. What names the declaration, as in "a
      --  command".

      procedure Check_Arguments;
      procedure Check_Generic;
      procedure Check_Ignores;
      --  A command that ignores a named signal names one that can be
      --  ignored, and has the Handle_Signal role, whose cap the main uses
      --  (Rose #1663).
      --  Report what is wrong with a type parameter, a stream argument
      --  that carries records, a field of T, and the defaults
      --  Standard_Input and Standard_Output (idle#142).
      procedure Check_Records;
      --  Report a record named after a role that isn't a stream role, a
      --  record that doesn't exist, and an argument that defaults to a
      --  Standard_Input that carries records (Rose #1216).
      procedure Check_Category;
      --  Report a Category of the role Item that is not a dotted name of
      --  lower-case parts (Rose ADR 0021). What a category allows is the
      --  rights broker's policy, so that is all there is to check.

      procedure Check_Keywords;
      --  Report a Keywords aspect of the package Item (Rose ADR 0077,
      --  section 1; idle#193) that isn't a list of keywords separated by
      --  a comma and a space: each keyword lower-case letters and digits,
      --  in parts joined by single dashes, at most 32 characters, none
      --  given twice, and at most 16 of them.

      procedure Check_Library;
      --  Report a Library aspect of the role Item (Rose ADR 0062) whose
      --  value is not a package name, as in Language.Raven, and a library
      --  role that also has a Category, that inherits other roles, or
      --  that is not one member of type Files.Directory: the library is
      --  public and read-only (Rose ADR 0050). Report a Major aspect that
      --  is not a major, "1" or "0.4" below 1.0.0, and one on a role with
      --  no Library (Rose ADR 0077, section 9).

      procedure Check_Members;
      procedure Check_Package;

      procedure Check_Replaceable;
      --  A command with the Replaceable aspect (Rose ADR 0032) is a
      --  server, has the Cap_Set_Service role, to make the cap set that
      --  its Caps returns, and has no argument called Previous, which is
      --  the version it replaces, or Saved, which is a state that it
      --  restores (Rose ADR 0032, section 10).

      procedure Check_Roles;

      procedure Check_Standard_Stream (Argument : Idle.Syntax.Argument);
      --  Report the default Standard_Input or Standard_Output of Argument
      --  unless Argument is in, and its type is that of the role's member
      --  (idle#52, idle#142).

      ---------------------
      -- Check_Arguments --
      ---------------------

      procedure Check_Arguments is
         Lists       : Natural := 0;
         List_Seen   : Boolean := False;
         Short_Names : Idle.Syntax.String_Vectors.Vector;
         Names       : Idle.Syntax.String_Vectors.Vector;
      begin
         for Placed of Signature (Item) loop
            Names.Append (Idle.Names.Key (To_String (Placed.Argument.Name)));
         end loop;

         for Argument of Item.Arguments loop
            declare
               use all type Idle.Syntax.Parameter_Mode;
               Name       : constant String := To_String (Argument.Name);
               Kind       : constant Argument_Type :=
                 Type_Of (Item, Argument);
               Short_Name : constant String :=
                 Commands.Aspect (Argument.Aspects, "Short_Name");
               Count      : Natural := 0;
            begin
               for Other of Names loop
                  if Other = Idle.Names.Key (Name) then
                     Count := Count + 1;
                  end if;
               end loop;
               if Count > 1 then
                  Error (Argument.Position,
                         "there is more than one argument called " & Name);
               end if;

               if Is_One_Of (Name, "help version") then
                  Error (Argument.Position,
                         Name & " is reserved: the shell handles --help and"
                         & " --version itself");
               end if;

               if Argument.Mode = In_Out_Mode then
                  Error (Argument.Position,
                         "a command argument is in or out, not in out:"
                         & " a value the command changes is an in and an"
                         & " out, and an object it changes is an in of a"
                         & " type that can change it");
               end if;

               if Argument.Mode = Out_Mode and then Argument.Has_Default
               then
                  Error (Argument.Default.Position,
                         "an out argument has no default");
               end if;

               --  A list of interfaces (Rose ADR 0012, section 6): an in
               --  argument, whose later interfaces are each a descendant
               --  of the first, once.

               if Argument.Accepts.Is_Empty then
                  null;
               elsif Kind /= Interface_Argument then
                  Error (Argument.Position,
                         "only an interface argument can have a list of"
                         & " interfaces");
               elsif Argument.Mode /= In_Mode then
                  Error (Argument.Position,
                         "only an in argument can have a list of"
                         & " interfaces: an out argument returns the one"
                         & " cap that the command chose");
               else
                  declare
                     First_Name : constant String :=
                       To_String (Argument.Of_Type.Name);
                     First      : Idle.Syntax.Interface_Declaration;
                     Has_First  : constant Boolean :=
                       Idle.Hierarchy.Find (Item, First_Name, First);
                     Seen       : Idle.Syntax.String_Vectors.Vector;
                  begin
                     Seen.Append (Idle.Names.Key (First_Name));
                     for Other of Argument.Accepts loop
                        declare
                           Found : Idle.Syntax.Interface_Declaration;
                        begin
                           if Seen.Contains (Idle.Names.Key (Other)) then
                              Error (Argument.Position,
                                     Other & " is in the list of " & Name
                                     & " more than once");
                           elsif not Idle.Hierarchy.Find (Item, Other, Found)
                             or else Found.Kind /= Interface_Unit
                           then
                              Error (Argument.Position,
                                     "unknown interface " & Other);
                           elsif Has_First
                             and then not
                               (for some Ancestor
                                  of Idle.Hierarchy.Ancestors (Found) =>
                                  Same (To_String (Ancestor.Name),
                                        To_String (First.Name)))
                           then
                              Error (Argument.Position,
                                     Other & " is not a descendant of "
                                     & First_Name & ", the first interface"
                                     & " of " & Name);
                           end if;
                           Seen.Append (Idle.Names.Key (Other));
                        end;
                     end loop;
                  end;
               end if;

               case Kind is
                  when Other_Argument =>
                     if Is_Code_Point (To_String (Argument.Of_Type.Name))
                     then
                        Error (Argument.Position, Code_Point_Only);
                     else
                        Error (Argument.Position,
                               "unknown type "
                               & To_String (Argument.Of_Type.Name)
                               & ": an argument is a Boolean, Natural,"
                               & " Positive, String, String_List or"
                               & " interface");
                     end if;
                  when Interface_Argument =>
                     if Defaults_To_Standard_Stream (Argument) then
                        Check_Standard_Stream (Argument);
                     elsif Defaults_To_Null (Argument) then
                        --  An out argument with a default is reported
                        --  above (idle#191).
                        if Argument.Mode = In_Mode
                          and then Is_Input_Stream (Item, Argument)
                        then
                           Error (Argument.Default.Position,
                                  "a stream argument can't default to"
                                  & " null: the shell opens it, so its"
                                  & " default is Standard_Input or"
                                  & " nothing");
                        end if;
                     elsif Argument.Has_Default then
                        Error (Argument.Default.Position,
                               "an interface argument has no default,"
                               & " other than Standard_Input,"
                               & " Standard_Output or null");
                     end if;
                  when String_List_Argument =>
                     if Argument.Mode = Out_Mode then
                        Error (Argument.Position,
                               "a String_List argument is always in");
                     end if;
                     Lists := Lists + 1;
                     if Lists > 1 then
                        Error (Argument.Position,
                               "only one argument can be a String_List");
                     end if;
                     if Short_Name /= "" then
                        Error (Argument.Position,
                               "a String_List argument takes the remaining"
                               & " positional words, so it has no short"
                               & " name");
                     end if;
                     if Argument.Has_Default then
                        Error (Argument.Default.Position,
                               "a String_List argument has no default");
                     end if;
                     List_Seen := True;
                  when others =>
                     if List_Seen
                       and then Short_Name = ""
                       and then Argument.Mode /= Out_Mode
                     then
                        Error (Argument.Position,
                               "a positional argument cannot follow the"
                               & " String_List argument, which takes the"
                               & " remaining words");
                     end if;
               end case;

               if Argument.Has_Default then
                  declare
                     Default : Idle.Syntax.Aspect_Value renames
                       Argument.Default;
                     Text    : constant String := To_String (Default.Text);
                     Value   : Long_Long_Long_Integer;
                  begin
                     case Kind is
                        when Boolean_Argument =>
                           if Default.Kind /= Idle.Syntax.Name_Value
                             or else not Is_One_Of (Text, "true false")
                           then
                              Error (Default.Position,
                                     "the default of a Boolean argument is"
                                     & " True or False");
                           end if;
                        when Natural_Argument | Positive_Argument =>
                           if Default.Kind /= Idle.Syntax.Integer_Value
                             or else not Idle.Literals.Value
                                           (Text, Value,
                                            Long_Long_Long_Integer
                                              (Integer'Last))
                             or else (Kind = Positive_Argument
                                      and then Value = 0)
                           then
                              Error (Default.Position,
                                     "the default of a "
                                     & (if Kind = Natural_Argument
                                        then "Natural" else "Positive")
                                     & " argument is an integer literal in"
                                     & " its range");
                           end if;
                        when String_Argument =>
                           if Default.Kind /= Idle.Syntax.String_Value then
                              Error (Default.Position,
                                     "the default of a String argument is"
                                     & " a string");
                           end if;
                        when String_List_Argument | Interface_Argument
                           | Other_Argument
                        =>
                           null;
                     end case;
                  end;
               end if;

               Check_Aspects
                 (Argument.Aspects, "Help", "Short_Name Short_Value",
                  "As_Interface With_Interrupt", "an argument");

               for Aspect of Argument.Aspects loop
                  declare
                     Aspect_Name : constant String := To_String (Aspect.Name);
                     Text        : constant String :=
                       To_String (Aspect.Value.Text);
                  begin
                     if Same (Aspect_Name, "Short_Name") then
                        if Aspect.Value.Kind /= Idle.Syntax.Character_Value
                          or else not Ada.Characters.Handling.Is_Alphanumeric
                                        (Text (Text'First))
                        then
                           Error (Aspect.Value.Position,
                                  "a short name is a letter or a digit, as"
                                  & " in 'n'");
                        elsif Short_Names.Contains (Text) then
                           Error (Aspect.Value.Position,
                                  "another argument has the short name '"
                                  & Text & "'");
                        else
                           Short_Names.Append (Text);
                        end if;
                     elsif Same (Aspect_Name, "Short_Value") then
                        if Kind /= Boolean_Argument then
                           Error (Aspect.Position,
                                  "only a Boolean argument has a short"
                                  & " value");
                        elsif Short_Name = "" then
                           Error (Aspect.Position,
                                  "a short value needs a short name");
                        elsif Aspect.Value.Kind /= Idle.Syntax.Name_Value
                          or else not Is_One_Of (Text, "true false")
                        then
                           Error (Aspect.Value.Position,
                                  "a short value is True or False");
                        end if;
                     elsif Same (Aspect_Name, "As_Interface") then
                        if not Defaults_To_Standard_Output (Argument) then
                           Error (Aspect.Position,
                                  "only an argument that defaults to"
                                  & " Standard_Output is passed as an"
                                  & " interface");
                        end if;
                     elsif Same (Aspect_Name, "With_Interrupt") then
                        if Kind /= Interface_Argument
                          or else Argument.Mode /= Idle.Syntax.In_Mode
                          or else not Argument.Accepts.Is_Empty
                          or else Is_Stream_Argument (Item, Argument)
                        then
                           Error (Aspect.Position,
                                  "only an in interface argument, and not"
                                  & " a list of interfaces or a stream, is"
                                  & " given the Interrupt of the process"
                                  & " that serves it");
                        end if;
                     end if;
                  end;
               end loop;
            end;
         end loop;
      end Check_Arguments;

      -------------------
      -- Check_Aspects --
      -------------------

      procedure Check_Aspects
        (Aspects : Idle.Syntax.Aspect_Vectors.Vector;
         Strings : String;
         Names   : String;
         Flags   : String;
         What    : String)
      is
         Seen : Idle.Syntax.String_Vectors.Vector;
      begin
         for Aspect of Aspects loop
            declare
               Name : constant String := To_String (Aspect.Name);
            begin
               if Seen.Contains (Idle.Names.Key (Name)) then
                  Error (Aspect.Position, "the aspect " & Name
                         & " is given more than once");
               end if;
               Seen.Append (Idle.Names.Key (Name));

               if Same (Name, "Live") then

                  --  The type of each argument chooses between the object
                  --  and a version of it.

                  Error (Aspect.Position,
                         "the Live aspect was removed by Rose ADR 0026: an"
                         & " argument's type chooses between the object and"
                         & " a version of it");
               elsif Is_One_Of (Name, Flags) then
                  if Aspect.Value.Kind /= Idle.Syntax.Name_Value
                    or else not Is_One_Of
                                  (To_String (Aspect.Value.Text),
                                   "true false")
                  then
                     Error (Aspect.Value.Position,
                            "the value of " & Name & " is True or False,"
                            & " or " & Name & " alone means True");
                  end if;
               elsif not Is_One_Of (Name, Strings)
                 and then not Is_One_Of (Name, Names)
               then
                  Error (Aspect.Position,
                         "unknown aspect " & Name & " of " & What);
               elsif not Aspect.Has_Value then
                  Error (Aspect.Position,
                         "the aspect " & Name & " needs a value");
               elsif Is_One_Of (Name, Strings)
                 and then Aspect.Value.Kind /= Idle.Syntax.String_Value
               then
                  Error (Aspect.Value.Position,
                         "the value of " & Name & " is a string");
               end if;
            end;
         end loop;
      end Check_Aspects;

      --------------------
      -- Check_Category --
      --------------------

      procedure Check_Category is
      begin
         for Aspect of Item.Aspects loop
            if Same (To_String (Aspect.Name), "Category")
              and then Aspect.Value.Kind = Idle.Syntax.String_Value
            then
               declare
                  Text  : constant String := To_String (Aspect.Value.Text);
                  Valid : Boolean := Text /= "";
                  Start : Boolean := True;
                  --  True at the first character of a part.
               begin
                  for Ch of Text loop
                     if Ch = '.' then
                        Valid := Valid and then not Start;
                        Start := True;
                     else
                        Valid := Valid
                          and then (Ch in 'a' .. 'z' | '0' .. '9' | '_');
                        Start := False;
                     end if;
                  end loop;

                  if not Valid or else Start then
                     Error (Aspect.Value.Position,
                            "a category is lower-case parts of letters,"
                            & " digits and underscores, separated by dots,"
                            & " as in hardware.ports");
                  end if;
               end;
            end if;
         end loop;
      end Check_Category;

      -------------------
      -- Check_Generic --
      -------------------

      procedure Check_Generic is
         use all type Idle.Syntax.Parameter_Mode;
         use type Idle.Syntax.Type_Kind;
         Parameter    : constant String := To_String (Item.Type_Parameter);
         Inputs       : Natural := 0;
         Outputs      : Natural := 0;
         Carrying_In  : Natural := 0;
         Declaring    : Idle.Syntax.Interface_Declaration;
         Found        : Idle.Syntax.Type_Declaration;

         function Is_Parameter (Name : String) return Boolean
         is (Parameter /= "" and then Same (Name, Parameter));

         procedure Check_Record
           (Position : Idle.Syntax.Source_Position;
            Name     : String);
         --  Report Name unless it is a record.

         ------------------
         -- Check_Record --
         ------------------

         procedure Check_Record
           (Position : Idle.Syntax.Source_Position;
            Name     : String)
         is
         begin
            if not Idle.Hierarchy.Find_Type (Item, Name, Declaring, Found)
            then
               Error (Position, "unknown record " & Name);
            elsif Found.Kind /= Idle.Syntax.Record_Type then
               Error (Position, Name & " is not a record");
            end if;
         end Check_Record;

      begin
         if Item.Bound /= Null_Unbounded_String then
            Check_Record (Item.Position, To_String (Item.Bound));
         end if;

         for Name of Item.Parent_Records loop
            if Is_Parameter (Name) then
               Error (Item.Position,
                      "a role names a record, not " & Parameter
                      & ": a type parameter is carried by stream"
                      & " arguments");
            end if;
         end loop;

         for Argument of Item.Arguments loop
            declare
               Name     : constant String := To_String (Argument.Name);
               Carries  : constant String := To_String (Argument.Carries);
               Field_Of : constant String := To_String (Argument.Field_Of);
               Is_In    : constant Boolean :=
                 Defaults_To_Standard_Input (Argument);
               Is_Out   : constant Boolean :=
                 Defaults_To_Standard_Output (Argument);
            begin
               if Is_In then
                  Inputs := Inputs + 1;
                  if Inputs = 2 then
                     Error (Argument.Default.Position,
                            "only one argument can default to"
                            & " Standard_Input");
                  end if;
               elsif Is_Out then
                  Outputs := Outputs + 1;
                  if Outputs = 2 then
                     Error (Argument.Default.Position,
                            "only one argument can default to"
                            & " Standard_Output");
                  end if;
               end if;

               if Carries = "" then
                  null;
               elsif not Is_In and then not Is_Out then
                  Error (Argument.Position,
                         Name & " carries "
                         & (if Is_Code_Point (Carries) then "Code_Point"
                            else "records")
                         & ", so it defaults to"
                         & " Standard_Input or Standard_Output");
               elsif Is_Parameter (Carries) then
                  if Is_In then
                     Carrying_In := Carrying_In + 1;
                  end if;
               elsif Is_Code_Point (Carries) then
                  null;  --  A built-in element, and not a record.
               else
                  Check_Record (Argument.Position, Carries);
               end if;

               if Field_Of = "" then
                  null;
               elsif not Is_Parameter (Field_Of) then
                  Error (Argument.Position,
                         Field_Of & " is not the command's type"
                         & " parameter");
               elsif Argument.Mode /= In_Mode then
                  Error (Argument.Position, "a field of " & Field_Of
                         & " is always in");
               elsif Argument.Has_Default then
                  Error (Argument.Default.Position,
                         "a field of " & Field_Of & " has no default");
               end if;
            end;
         end loop;

         if Parameter /= "" and then Carrying_In = 0 then
            Error (Item.Position,
                   "no argument that defaults to Standard_Input carries "
                   & Parameter & ", so its records are never known");
         end if;

         if Outputs > 0
           and then (for some Ancestor of Idle.Hierarchy.Ancestors (Item) =>
                       (for some Member of Ancestor.Arguments =>
                          Same (To_String (Member.Name), "Standard_Output")))
         then
            Error (Item.Position,
                   "an argument defaults to Standard_Output, so the"
                   & " command has no Standard_Output role");
         end if;
      end Check_Generic;

      -------------------
      -- Check_Ignores --
      -------------------

      procedure Check_Ignores is
      begin
         for Aspect of Item.Aspects loop
            if Same (To_String (Aspect.Name), "Ignores") then
               if not Same (To_String (Aspect.Value.Text), "Interrupt") then
                  Error (Aspect.Value.Position,
                         "only Interrupt can be ignored: Terminate always"
                         & " ends a process, and Stop is not yet a"
                         & " signal");
               end if;

               if not (for some Ancestor of Idle.Hierarchy.Ancestors (Item)
                         => Same (Simple_Name (To_String (Ancestor.Name)),
                                  "Handle_Signal"))
               then
                  Error (Aspect.Position,
                         "a command that ignores a signal needs the"
                         & " Handle_Signal role, whose cap tells the"
                         & " kernel");
               end if;
            end if;
         end loop;
      end Check_Ignores;

      --------------------
      -- Check_Keywords --
      --------------------

      procedure Check_Keywords is
         Max_Keywords : constant := 16;
         Max_Length   : constant := 32;
         Separator    : constant String := ", ";
      begin
         for Aspect of Item.Aspects loop
            if Same (To_String (Aspect.Name), "Keywords")
              and then Aspect.Value.Kind = Idle.Syntax.String_Value
            then
               declare
                  Text  : constant String := To_String (Aspect.Value.Text);
                  Seen  : Idle.Syntax.String_Vectors.Vector;
                  First : Positive := Text'First;
                  Last  : Natural;

                  function Is_Keyword (Word : String) return Boolean;
                  --  Whether Word is lower-case letters and digits, in
                  --  parts joined by single dashes

                  ----------------
                  -- Is_Keyword --
                  ----------------

                  function Is_Keyword (Word : String) return Boolean is
                     Start : Boolean := True;
                     --  True at the first character of a part
                  begin
                     if Word = "" then
                        return False;
                     end if;
                     for Ch of Word loop
                        if Ch = '-' then
                           if Start then
                              return False;
                           end if;
                           Start := True;
                        elsif Ch in 'a' .. 'z' | '0' .. '9' then
                           Start := False;
                        else
                           return False;
                        end if;
                     end loop;
                     return not Start;
                  end Is_Keyword;

               begin
                  loop
                     Last := Ada.Strings.Fixed.Index
                       (Text (First .. Text'Last), Separator);
                     if Last = 0 then
                        Last := Text'Last;
                     else
                        Last := Last - 1;
                     end if;

                     declare
                        Word : constant String := Text (First .. Last);
                     begin
                        if not Is_Keyword (Word) then
                           Error (Aspect.Value.Position,
                                  "Keywords is a list of keywords, as in"
                                  & " ""game, interactive-fiction"": each"
                                  & " is lower-case letters and digits, in"
                                  & " parts joined by single dashes, and"
                                  & " a comma and a space separate them");
                           exit;
                        elsif Word'Length > Max_Length then
                           Error (Aspect.Value.Position,
                                  "the keyword " & Word & " is longer than"
                                  & Max_Length'Image & " characters");
                        elsif Seen.Contains (Word) then
                           Error (Aspect.Value.Position,
                                  "the keyword " & Word
                                  & " is given more than once");
                        end if;
                        Seen.Append (Word);
                     end;

                     exit when Last = Text'Last;
                     First := Last + Separator'Length + 1;
                  end loop;

                  if Natural (Seen.Length) > Max_Keywords then
                     Error (Aspect.Value.Position,
                            "a package has at most" & Max_Keywords'Image
                            & " keywords");
                  end if;
               end;
            end if;
         end loop;
      end Check_Keywords;

      -------------------
      -- Check_Library --
      -------------------

      procedure Check_Library is

         function Is_Major (Text : String) return Boolean;
         --  Text is a number with no leading zero, as in 1, or 0.MINOR,
         --  as in 0.4, the major of a version below 1.0.0: as Rose's
         --  scripts/package-format.py has it.

         --------------
         -- Is_Major --
         --------------

         function Is_Major (Text : String) return Boolean is

            function Is_Number (Part : String) return Boolean
            is (Part /= ""
                and then (for all Ch of Part => Ch in '0' .. '9')
                and then (Part = "0" or else Part (Part'First) /= '0'));

         begin
            if Text'Length > 2
              and then Text (Text'First .. Text'First + 1) = "0."
            then
               return Is_Number (Text (Text'First + 2 .. Text'Last));
            else
               return Is_Number (Text) and then Text /= "0";
            end if;
         end Is_Major;

      begin
         for Aspect of Item.Aspects loop
            if Same (To_String (Aspect.Name), "Major")
              and then Aspect.Value.Kind = Idle.Syntax.String_Value
            then
               if not Is_Major (To_String (Aspect.Value.Text)) then
                  Error (Aspect.Value.Position,
                         "a major is a number, as in ""1"", or 0.MINOR"
                         & " below 1.0.0, as in ""0.4""");
               end if;

               if not Has_Aspect (Item.Aspects, "Library") then
                  Error (Aspect.Position,
                         "only a library role has a major: the major of"
                         & " the package that its Library names");
               end if;
            end if;

            if Same (To_String (Aspect.Name), "Library")
              and then Aspect.Value.Kind = Idle.Syntax.String_Value
            then
               declare
                  use Ada.Characters.Handling;
                  Text  : constant String := To_String (Aspect.Value.Text);
                  Valid : Boolean := Text /= "";
                  Start : Boolean := True;
                  --  True at the first character of a part.
                  Last  : Character := ' ';
                  --  The character before this one in the part.
               begin
                  for Ch of Text loop
                     if Ch = '.' then
                        Valid := Valid and then not Start and then Last /= '_';
                        Start := True;
                     elsif Start then
                        Valid := Valid and then Is_Letter (Ch);
                        Start := False;
                     else
                        Valid := Valid
                          and then (Is_Alphanumeric (Ch)
                                    or else (Ch = '_' and then Last /= '_'));
                     end if;
                     Last := Ch;
                  end loop;

                  if not Valid or else Start or else Last = '_' then
                     Error (Aspect.Value.Position,
                            "a library is named by its package, as in"
                            & " Language.Raven");
                  end if;
               end;

               if Has_Aspect (Item.Aspects, "Category") then
                  Error (Aspect.Position,
                         "a library role has no category: the library is"
                         & " public");
               end if;

               if not Item.Parents.Is_Empty then
                  Error (Aspect.Position,
                         "a library role can't inherit other roles");
               end if;

               declare
                  Found : Idle.Syntax.Interface_Declaration;
               begin
                  if Natural (Item.Arguments.Length) /= 1
                    or else not Idle.Hierarchy.Find
                      (Item,
                       To_String (Item.Arguments.First_Element.Of_Type.Name),
                       Found)
                    or else not Same (To_String (Found.Name),
                                      "Files.Directory")
                  then
                     Error (Aspect.Position,
                            "a library role is one member of type"
                            & " Files.Directory: the library is read-only");
                  end if;
               end;
            end if;
         end loop;
      end Check_Library;

      -------------------
      -- Check_Members --
      -------------------

      procedure Check_Members is
         Names : Idle.Syntax.String_Vectors.Vector;
      begin
         for Member of Item.Arguments loop
            declare
               Name  : constant String := To_String (Member.Name);
               Found : Idle.Syntax.Interface_Declaration;
               Type_Name : constant String :=
                 To_String (Member.Of_Type.Name);
            begin
               if Names.Contains (Idle.Names.Key (Name)) then
                  Error (Member.Position,
                         "there is more than one member called " & Name);
               end if;
               Names.Append (Idle.Names.Key (Name));

               if not Idle.Hierarchy.Find (Item, Type_Name, Found)
                 or else Found.Kind /= Interface_Unit
               then
                  Error (Member.Position,
                         "unknown interface " & Type_Name);
               end if;
            end;
         end loop;
      end Check_Members;

      -------------------
      -- Check_Package --
      -------------------

      procedure Check_Package is
         Name  : constant String := Package_Name (Item);
         Found : Idle.Syntax.Interface_Declaration;
      begin
         if Name = "" then
            Error (Item.Position,
                   "a command is named as a child of its package, as in"
                   & " Rose.Core.Echo");
         elsif not Idle.Hierarchy.Find (Item, Name, Found) then
            Error (Item.Position,
                   "package " & Name & " not found: no "
                   & Idle.Hierarchy.Declaration_File (Item, Name)
                   & " declares it");
         elsif Found.Kind /= Package_Unit then
            Error (Item.Position, Name & " is not a package");
         end if;
      end Check_Package;

      -------------------
      -- Check_Records --
      -------------------

      procedure Check_Records is
         use type Ada.Containers.Count_Type;
         use type Idle.Syntax.Type_Kind;
      begin
         for Index in Item.Parents.First_Index .. Item.Parents.Last_Index loop
            declare
               Role_Name   : constant String := Item.Parents (Index);
               Record_Name : constant String :=
                 Stream_Record (Item, Role_Name);
               Role        : Idle.Syntax.Interface_Declaration;
               Declaring   : Idle.Syntax.Interface_Declaration;
               Found       : Idle.Syntax.Type_Declaration;
               Code_Point  : constant Boolean := Is_Code_Point (Record_Name);
               --  A stream of the built-in element, which isn't a record
               --  (idle#177).
            begin
               if Record_Name = ""
                 or else (Item.Type_Parameter /= Null_Unbounded_String
                          and then Same (Record_Name,
                                         To_String (Item.Type_Parameter)))
               then
                  null;  --  Check_Generic reports a type parameter.
               elsif not Idle.Hierarchy.Find (Item, Role_Name, Role)
                 or else Role.Kind /= Role_Unit
               then
                  null;  --  Check_Roles reports it.
               elsif Role.Arguments.Length /= 1
                 or else not Is_One_Of
                   (To_String (Role.Arguments.First_Element.Name),
                    "standard_input standard_output standard_error")
               then
                  Error (Item.Position,
                         Role_Name & " is not a stream role, so it names"
                         & " no record: only Standard_Input,"
                         & " Standard_Output and Standard_Error do");
               elsif not Code_Point
                 and then not Idle.Hierarchy.Find_Type
                                (Item, Record_Name, Declaring, Found)
               then
                  Error (Item.Position, "unknown record " & Record_Name);
               elsif not Code_Point
                 and then Found.Kind /= Idle.Syntax.Record_Type
               then
                  Error (Item.Position, Record_Name & " is not a record");
               elsif Same (To_String (Role.Arguments.First_Element.Name),
                           "Standard_Input")
               then
                  for Argument of Item.Arguments loop
                     if Defaults_To_Standard_Input (Argument) then
                        Error (Argument.Default.Position,
                               To_String (Argument.Name)
                               & " can't default to Standard_Input,"
                               & " which carries "
                               & (if Code_Point then "Code_Point"
                                  else Record_Name & " records"));
                     end if;
                  end loop;
               end if;
            end;
         end loop;
      end Check_Records;

      -----------------------
      -- Check_Replaceable --
      -----------------------

      procedure Check_Replaceable is
         Has_Service : Boolean := False;
      begin
         if not Has_Aspect (Item.Aspects, "Replaceable") then
            return;
         end if;

         for Ancestor of Idle.Hierarchy.Ancestors (Item) loop
            if Same (Simple_Name (To_String (Ancestor.Name)),
                     "Cap_Set_Service")
            then
               Has_Service := True;
            end if;
         end loop;

         if not Has_Aspect (Item.Aspects, "Server") then
            Error (Item.Position,
                   "a Replaceable command is a server, so it needs the"
                   & " Server aspect");
         end if;

         if not Has_Service then
            Error (Item.Position,
                   "a Replaceable command needs the Cap_Set_Service role,"
                   & " to make the cap set that its Caps returns");
         end if;

         for Argument of Item.Arguments loop
            if Same (To_String (Argument.Name), "Previous") then
               Error (Argument.Position,
                      "Previous is reserved: it is the version that a"
                      & " Replaceable command replaces");
            elsif Same (To_String (Argument.Name), "Saved") then
               Error (Argument.Position,
                      "Saved is reserved: it is a state that a"
                      & " Replaceable command restores");
            end if;
         end loop;
      end Check_Replaceable;

      -----------------
      -- Check_Roles --
      -----------------

      procedure Check_Roles is
      begin
         for Ancestor of Idle.Hierarchy.Ancestors (Item) loop
            if Ancestor.Kind /= Role_Unit then
               Error (Item.Position,
                      To_String (Ancestor.Name)
                      & " is not a role, so it cannot be inherited by a "
                      & (if Item.Kind = Command_Unit
                         then "command" else "role"));
            end if;
         end loop;

         --  An optional role is one that the shell can leave out, which
         --  only a categorised role can be: a public role is always given
         --  (Rose ADR 0021). Its category has to be its own, since the
         --  roles it inherits would be given or asked for as usual.

         for Name of Item.Optional_Parents loop
            declare
               Role : Idle.Syntax.Interface_Declaration;
            begin
               if Idle.Hierarchy.Find (Item, Name, Role)
                 and then Role.Kind = Role_Unit
               then
                  if not Has_Aspect (Role.Aspects, "Category") then
                     Error (Item.Position,
                            To_String (Role.Name)
                            & " has no category, so it can't be optional:"
                            & " a public role is always given");
                  elsif not Role.Parents.Is_Empty then
                     Error (Item.Position,
                            To_String (Role.Name)
                            & " inherits other roles, so it can't be"
                            & " optional");
                  end if;
               end if;
            end;
         end loop;
      end Check_Roles;

      ---------------------------
      -- Check_Standard_Stream --
      ---------------------------

      procedure Check_Standard_Stream (Argument : Idle.Syntax.Argument) is
         use all type Idle.Syntax.Parameter_Mode;
         Role : Idle.Syntax.Interface_Declaration;
         Name : constant String :=
           (if Defaults_To_Standard_Input (Argument) then "Standard_Input"
            else "Standard_Output");
      begin
         --  An out argument has no default, which is reported already.

         if Argument.Mode /= In_Mode then
            null;
         elsif not Idle.Hierarchy.Find
                     (Item, To_String (Argument.Default.Text), Role)
           or else Role.Kind /= Role_Unit
           or else Natural (Role.Arguments.Length) /= 1
         then
            Error (Argument.Default.Position,
                   To_String (Argument.Default.Text)
                   & " is not a role with one member");
         elsif not Same
                     (To_String (Argument.Of_Type.Name),
                      To_String (Role.Arguments.First_Element.Of_Type.Name))
         then
            Error (Argument.Default.Position,
                   "only an argument of type "
                   & To_String (Role.Arguments.First_Element.Of_Type.Name)
                   & " can default to " & Name);
         end if;
      end Check_Standard_Stream;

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
      end Error;

   begin
      case Item.Kind is
         when Command_Unit =>
            Check_Package;
            Check_Roles;
            Check_Aspects
              (Item.Aspects,
               "Summary Description Name Authors Version Copyright",
               "Server Replaceable Ignores", "Transient", "a command");
            Check_Arguments;
            Check_Generic;
            Check_Ignores;
            Check_Records;
            Check_Replaceable;
         when Package_Unit =>
            Check_Aspects
              (Item.Aspects,
               "Title Version Copyright Authors Summary Keywords License"
               & " Help_Footer",
               "", "", "a package");
            Check_Keywords;
         when Role_Unit =>
            Check_Roles;
            Check_Aspects
              (Item.Aspects, "Category Library Major", "", "",
               "a role");
            Check_Category;
            Check_Library;
            Check_Members;
         when Interface_Unit =>
            null;
      end case;
      return Idle.Diagnostics.Error_Count = Errors_Before;
   end Check;

   --------------------------------
   -- Defaults_To_Standard_Input --
   --------------------------------

   function Defaults_To_Standard_Input
     (Item : Idle.Syntax.Argument)
      return Boolean
   is (Item.Has_Default
       and then Item.Default.Kind = Idle.Syntax.Name_Value
       and then Same (Simple_Name (To_String (Item.Default.Text)),
                      "Standard_Input"));

   ----------------------
   -- Defaults_To_Null --
   ----------------------

   function Defaults_To_Null
     (Item : Idle.Syntax.Argument)
      return Boolean
   is (Item.Has_Default
       and then Item.Default.Kind = Idle.Syntax.Name_Value
       and then Same (To_String (Item.Default.Text), "null"));

   ---------------------------------
   -- Defaults_To_Standard_Output --
   ---------------------------------

   function Defaults_To_Standard_Output
     (Item : Idle.Syntax.Argument)
      return Boolean
   is (Item.Has_Default
       and then Item.Default.Kind = Idle.Syntax.Name_Value
       and then Same (Simple_Name (To_String (Item.Default.Text)),
                      "Standard_Output"));

   ------------
   -- Detail --
   ------------

   function Detail
     (Item : Idle.Syntax.Interface_Declaration;
      Name : String)
      return String
   is
      Name_Text : constant String := To_String (Item.Name);
      Dot       : constant Natural :=
        Ada.Strings.Fixed.Index (Name_Text, ".", Ada.Strings.Backward);
      Enclosing : Idle.Syntax.Interface_Declaration;
   begin
      if Has_Aspect (Item.Aspects, Name) then
         return Aspect (Item.Aspects, Name);
      elsif not Is_One_Of (Name, "version copyright authors license"
                                 & " help_footer")
      then
         return "";
      end if;

      --  The nearest enclosing package that is declared in IDL; ancestors
      --  that are Ada packages, such as Rose, have no file.

      declare
         Prefix : Natural := Dot;
      begin
         while Prefix > 0 loop
            declare
               Outer : constant String :=
                 Name_Text (Name_Text'First .. Prefix - 1);
            begin
               if Idle.Hierarchy.Find (Item, Outer, Enclosing)
                 and then Enclosing.Kind in Idle.Syntax.Package_Unit
               then
                  return Detail (Enclosing, Name);
               end if;
               Prefix :=
                 Ada.Strings.Fixed.Index (Outer, ".", Ada.Strings.Backward);
            end;
         end loop;
      end;
      return "";
   end Detail;

   ------------------------
   -- Carries_Code_Point --
   ------------------------

   function Carries_Code_Point
     (Item : Idle.Syntax.Interface_Declaration)
      return Boolean
   is ((for some Name of Item.Parent_Records => Is_Code_Point (Name))
       or else (for some Argument of Item.Arguments =>
                  Is_Code_Point (To_String (Argument.Carries))));

   -----------------
   -- Find_Record --
   -----------------

   function Find_Record
     (Item      : Idle.Syntax.Interface_Declaration;
      Name      : String;
      Declaring : out Idle.Syntax.Interface_Declaration;
      Found     : out Idle.Syntax.Type_Declaration)
      return Boolean
   is
      use all type Idle.Syntax.Type_Kind;
   begin
      return Idle.Hierarchy.Find_Type (Item, Name, Declaring, Found)
        and then Found.Kind = Record_Type;
   end Find_Record;

   ----------------
   -- Has_Aspect --
   ----------------

   function Has_Aspect
     (Aspects : Idle.Syntax.Aspect_Vectors.Vector;
      Name    : String)
      return Boolean
   is (for some Item of Aspects => Same (To_String (Item.Name), Name));

   ---------------------
   -- Is_Input_Stream --
   ---------------------

   function Is_Input_Stream
     (Near     : Idle.Syntax.Interface_Declaration;
      Argument : Idle.Syntax.Argument)
      return Boolean
   is
      use all type Idle.Syntax.Parameter_Mode;
      use type Idle.Syntax.Unit_Kind;
      Type_Name : constant String := To_String (Argument.Of_Type.Name);
      Dot       : constant Natural :=
        Ada.Strings.Fixed.Index (Type_Name, ".", Ada.Strings.Backward);
      Role_Name : constant String :=
        Type_Name (Type_Name'First .. Dot) & "Standard_Input";
      Role      : Idle.Syntax.Interface_Declaration;
   begin
      if Argument.Mode /= In_Mode then
         return False;
      elsif Defaults_To_Standard_Input (Argument) then
         return True;
      else
         return Idle.Hierarchy.Find (Near, Role_Name, Role)
           and then Role.Kind = Idle.Syntax.Role_Unit
           and then Natural (Role.Arguments.Length) = 1
           and then Same
                      (Type_Name,
                       To_String (Role.Arguments.First_Element.Of_Type.Name));
      end if;
   end Is_Input_Stream;

   --------------------
   -- Ignored_Signal --
   --------------------

   function Ignored_Signal
     (Item : Idle.Syntax.Interface_Declaration)
      return String
   is (Aspect (Item.Aspects, "Ignores", ""));

   ----------------------------
   -- Is_Passed_As_Interface --
   ----------------------------

   function Is_Passed_As_Interface
     (Item : Idle.Syntax.Argument)
      return Boolean
   is (Same (Aspect (Item.Aspects, "As_Interface", "False"), "True"));

   ------------------
   -- Is_Transient --
   ------------------

   function Is_Transient
     (Item : Idle.Syntax.Interface_Declaration)
      return Boolean
   is (Same (Aspect (Item.Aspects, "Transient", "False"), "True"));

   ---------------
   -- Is_One_Of --
   ---------------

   function Is_One_Of (Name : String; Names : String) return Boolean is
      Key   : constant String := Idle.Names.Key (Name);
      First : Positive := Names'First;
   begin
      for Index in Names'Range loop
         if Names (Index) = ' ' or else Index = Names'Last then
            declare
               Last : constant Natural :=
                 (if Names (Index) = ' ' then Index - 1 else Index);
            begin
               if Idle.Names.Key (Names (First .. Last)) = Key then
                  return True;
               end if;
               First := Index + 1;
            end;
         end if;
      end loop;
      return False;
   end Is_One_Of;

   ----------------------
   -- Is_Transactional --
   ----------------------

   function Is_Transactional
     (Near : Idle.Syntax.Interface_Declaration;
      Item : Idle.Syntax.Argument)
      return Boolean
   is (Is_Transactional (Near, To_String (Item.Of_Type.Name)));

   function Is_Transactional
     (Near      : Idle.Syntax.Interface_Declaration;
      Type_Name : String)
      return Boolean
   is
      use all type Idle.Syntax.Unit_Kind;
      Found : Idle.Syntax.Interface_Declaration;
   begin
      if not Idle.Hierarchy.Find (Near, Type_Name, Found)
        or else Found.Kind /= Interface_Unit
      then
         return False;
      end if;

      return Same (Simple_Name (To_String (Found.Name)), "Transactional")
        or else (for some Ancestor of Idle.Hierarchy.Ancestors (Found) =>
                   Same (Simple_Name (To_String (Ancestor.Name)),
                         "Transactional"));
   end Is_Transactional;

   -----------------
   -- Launch_Name --
   -----------------

   function Launch_Name (Placed : Placed_Argument) return String is
      Member : constant String := To_String (Placed.Argument.Name);
      Role   : constant String := To_String (Placed.Role);
   begin
      if Role = "" then
         return Member;
      elsif Same (Simple_Name (Role), Member) then
         return Role;
      else
         return Role & "." & Member;
      end if;
   end Launch_Name;

   ------------------
   -- Package_Name --
   ------------------

   function Package_Name
     (Item : Idle.Syntax.Interface_Declaration)
      return String
   is
      Name : constant String := To_String (Item.Name);
      Dot  : constant Natural :=
        Ada.Strings.Fixed.Index (Name, ".", Ada.Strings.Backward);
   begin
      return (if Dot = 0 then "" else Name (Name'First .. Dot - 1));
   end Package_Name;

   ----------------------
   -- Passes_Interrupt --
   ----------------------

   function Passes_Interrupt
     (Item : Idle.Syntax.Argument)
      return Boolean
   is (Same (Aspect (Item.Aspects, "With_Interrupt", "False"), "True"));

   ---------------
   -- Signature --
   ---------------

   function Signature
     (Item : Idle.Syntax.Interface_Declaration)
      return Placed_Vectors.Vector
   is
      use all type Idle.Syntax.Parameter_Mode;
      Result      : Placed_Vectors.Vector;
      Next_Word   : Natural := 0;
      Next_Cap    : Natural := 0;
      String_Args : Natural := 0;
      Next_Item   : Positive := 1;
      Next_Result_Word : Positive := 1;
      Next_Result_Item : Positive := 1;
      Next_Result_Cap  : Natural := 0;
      Arguments        : Idle.Syntax.Argument_Vectors.Vector :=
        Item.Arguments;
      --  The declared arguments, and for a bound the one that the shell
      --  passes its view in, last (idle#142).

      function Record_Of (Role_Name : String) return String;
      --  The record named after the role Role_Name, named by its
      --  interface, or as written if there is no such record.

      ---------------
      -- Record_Of --
      ---------------

      function Record_Of (Role_Name : String) return String is
         Written   : constant String := Stream_Record (Item, Role_Name);
         Declaring : Idle.Syntax.Interface_Declaration;
         Found     : Idle.Syntax.Type_Declaration;
      begin
         if Written = ""
           or else not Find_Record (Item, Written, Declaring, Found)
         then
            return Written;
         else
            return To_String (Declaring.Name) & "."
              & To_String (Found.Name);
         end if;
      end Record_Of;

   begin
      if Item.Bound /= Null_Unbounded_String then
         Arguments.Append
           (Idle.Syntax.Argument'
              (Name     => To_Unbounded_String (View_Argument_Name (Item)),
               Of_Type  =>
                 (Name         => To_Unbounded_String ("String"),
                  Is_Interface => False),
               View_Of  => Item.Type_Parameter,
               Position => Item.Position,
               others   => <>));
      end if;

      for Role of Idle.Hierarchy.Ancestors (Item) loop
         for Member of Role.Arguments loop
            declare
               Name : constant String := To_String (Member.Name);
            begin
               Result.Append
                 (Placed_Argument'
                    (Argument => Member,
                     Role     => Role.Name,
                     Category =>
                       To_Unbounded_String
                         (Aspect (Role.Aspects, "Category")),
                     Library  =>
                       To_Unbounded_String
                         (Aspect (Role.Aspects, "Library")),
                     Major    =>
                       To_Unbounded_String
                         (Aspect (Role.Aspects, "Major")),
                     Optional =>
                       Item.Optional_Parents.Contains
                         (Idle.Names.Key (To_String (Role.Name))),
                     Stream   =>
                       (if Same (Name, "Standard_Input") then Input_Stream
                        elsif Same (Name, "Standard_Output")
                        then Output_Stream
                        elsif Same (Name, "Standard_Error") then Error_Stream
                        else No_Stream),
                     Record_Name =>
                       (if Is_One_Of
                          (Name,
                           "standard_input standard_output standard_error")
                        then To_Unbounded_String
                               (Record_Of (To_String (Role.Name)))
                        else Null_Unbounded_String),
                     System   =>
                       (if Same (Name, "Create_Endpoint")
                        then Create_Endpoint_Cap
                        elsif Same (Name, "Delete_Cap") then Delete_Cap
                        elsif Same (Name, "Rescind_Cap") then Rescind_Cap
                        elsif Same (Name, "Handle_Signal")
                        then Handle_Signal_Cap
                        else No_System_Cap),
                     Kind     => Interface_Argument,
                     Where    => (Cap_Place, Next_Cap, 0),
                     Result   => <>,
                     Selector => <>,
                     Interrupt => <>));
               Next_Cap := Next_Cap + 1;
            end;
         end loop;
      end loop;

      for Argument of Arguments loop
         if Type_Of (Item, Argument) = String_Argument
           and then Argument.Mode /= Out_Mode
         then
            String_Args := String_Args + 1;
         end if;
      end loop;

      for Argument of Arguments loop
         declare
            Kind     : constant Argument_Type := Type_Of (Item, Argument);
            Where    : Place := (Kind => No_Place, others => <>);
            Answer   : Place := (Kind => No_Place, others => <>);
            Selector : Place := (Kind => No_Place, others => <>);
            Interrupt : Place := (Kind => No_Place, others => <>);
         begin
            if Argument.Mode /= Out_Mode then
               case Kind is
                  when Boolean_Argument | Natural_Argument
                     | Positive_Argument | Other_Argument
                  =>
                     Where := (Word_Place, Next_Word, 0);
                     Next_Word := Next_Word + 1;
                  when String_Argument =>
                     Where := (Item_Place, Next_Item, 0);
                     Next_Item := Next_Item + 1;
                  when String_List_Argument =>
                     Where := (List_Place, String_Args + 1, Next_Word);
                     Next_Word := Next_Word + 1;
                  when Interface_Argument =>
                     Where := (Cap_Place, Next_Cap, 0);
                     Next_Cap := Next_Cap + 1;
                     if not Argument.Accepts.Is_Empty then
                        Selector := (Word_Place, Next_Word, 0);
                        Next_Word := Next_Word + 1;
                     end if;
                     if Passes_Interrupt (Argument) then
                        Interrupt := (Cap_Place, Next_Cap, 0);
                        Next_Cap := Next_Cap + 1;
                     end if;
               end case;
            end if;

            if Argument.Mode /= In_Mode then
               case Kind is
                  when Boolean_Argument | Natural_Argument
                     | Positive_Argument
                  =>
                     Answer := (Word_Place, Next_Result_Word, 0);
                     Next_Result_Word := Next_Result_Word + 1;
                  when String_Argument =>
                     Answer := (Item_Place, Next_Result_Item, 0);
                     Next_Result_Item := Next_Result_Item + 1;
                  when Interface_Argument =>
                     Answer := (Cap_Place, Next_Result_Cap, 0);
                     Next_Result_Cap := Next_Result_Cap + 1;
                  when String_List_Argument | Other_Argument =>
                     null;
               end case;
            end if;

            Result.Append
              (Placed_Argument'
                 (Argument => Argument,
                  Role     => Null_Unbounded_String,
                  Category => Null_Unbounded_String,
                  Library  => Null_Unbounded_String,
                  Major    => Null_Unbounded_String,
                  Optional => False,
                  Stream   => No_Stream,
                  Record_Name => Null_Unbounded_String,
                  System   => No_System_Cap,
                  Kind     => Kind,
                  Where    => Where,
                  Result   => Answer,
                  Selector => Selector,
                  Interrupt => Interrupt));
         end;
      end loop;

      return Result;
   end Signature;

   -----------------
   -- Simple_Name --
   -----------------

   function Simple_Name (Name : String) return String is
      Dot : constant Natural :=
        Ada.Strings.Fixed.Index (Name, ".", Ada.Strings.Backward);
   begin
      return (if Dot = 0 then Name else Name (Dot + 1 .. Name'Last));
   end Simple_Name;

   -----------------------
   -- Standard_Input_Of --
   -----------------------

   function Standard_Input_Of
     (Item : Idle.Syntax.Interface_Declaration)
      return String
   is
   begin
      if Item.Type_Parameter = Null_Unbounded_String then
         return "";
      end if;
      for Argument of Item.Arguments loop
         if Defaults_To_Standard_Input (Argument)
           and then Same (To_String (Argument.Carries),
                          To_String (Item.Type_Parameter))
         then
            return To_String (Argument.Name);
         end if;
      end loop;
      return "";
   end Standard_Input_Of;

   -------------------
   -- Is_Code_Point --
   -------------------

   function Is_Code_Point (Name : String) return Boolean
   is (Idle.Names.Key (Name) = "code_point");

   -------------------
   -- Stream_Record --
   -------------------

   function Stream_Record
     (Item : Idle.Syntax.Interface_Declaration;
      Role : String)
      return String
   is
   begin
      for Index in Item.Parents.First_Index .. Item.Parents.Last_Index loop
         if Same (Item.Parents (Index), Role)
           and then Index <= Item.Parent_Records.Last_Index
         then
            return Item.Parent_Records (Index);
         end if;
      end loop;
      return "";
   end Stream_Record;

   -------------
   -- Type_Of --
   -------------

   function Type_Of
     (Near : Idle.Syntax.Interface_Declaration;
      Item : Idle.Syntax.Argument)
      return Argument_Type
   is
      Name  : constant String := To_String (Item.Of_Type.Name);
      Found : Idle.Syntax.Interface_Declaration;
   begin
      if Item.Field_Of /= Null_Unbounded_String then
         return String_Argument;
      elsif Item.Of_Type.Is_Interface then
         return Interface_Argument;
      elsif Same (Name, "Boolean") then
         return Boolean_Argument;
      elsif Same (Name, "Natural") then
         return Natural_Argument;
      elsif Same (Name, "Positive") then
         return Positive_Argument;
      elsif Same (Name, "String") then
         return String_Argument;
      elsif Same (Name, "String_List") then
         return String_List_Argument;
      elsif Idle.Hierarchy.Find (Near, Name, Found)
        and then Found.Kind in Idle.Syntax.Interface_Unit
      then
         return Interface_Argument;
      else
         return Other_Argument;
      end if;
   end Type_Of;

end Idle.Commands;
