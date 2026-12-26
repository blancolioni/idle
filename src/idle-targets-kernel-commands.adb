with Ada.Characters.Latin_1;
with Ada.Strings.Fixed;
with Ada.Strings.Unbounded;

with Syn;
with Syn.Factory;
with Syn.Units;

with Idle.Commands;
with Idle.Diagnostics;
with Idle.Endpoints;
with Idle.Hierarchy;
with Idle.Host_Backings;
with Idle.Names;
with Idle.Targets.Kernel.Support;

package body Idle.Targets.Kernel.Commands is

   use Ada.Strings.Unbounded;
   use Idle.Targets.Kernel.Support;
   use type Syn.Node_Array;

   Chunk_Length : constant := 60;
   --  The longest string literal written in one piece; longer strings
   --  are joined from several, so that lines stay short.

   function Check_Host
     (Item      : Idle.Syntax.Interface_Declaration;
      Signature : Idle.Commands.Placed_Vectors.Vector)
      return Boolean;
   --  Report what the host target can't build of the command Item
   --  (idle#133): a server, a replaceable command, a system cap, an out
   --  or in out argument, a list of interfaces, and an interface argument
   --  or role member whose interface has no host backing. True if there
   --  is none.

   function Escape (Text : String) return String;
   --  Text, with each "\" written "\\" and each line break "\n", for a
   --  value in the metadata.

   function String_Value
     (F    : in out Syn.Factory.Factory;
      Text : String)
      return not null Syn.Node_Access;
   --  An expression for the string Text: literals of at most Chunk_Length
   --  characters, broken after a space where there is one, joined by "&",
   --  with ASCII.LF for each line break.

   ----------------
   -- Check_Host --
   ----------------

   function Check_Host
     (Item      : Idle.Syntax.Interface_Declaration;
      Signature : Idle.Commands.Placed_Vectors.Vector)
      return Boolean
   is
      use all type Idle.Commands.Argument_Type;
      use all type Idle.Commands.Stream;
      use all type Idle.Commands.System_Cap;
      use all type Idle.Syntax.Parameter_Mode;
      Errors_Before : constant Natural := Idle.Diagnostics.Error_Count;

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
           (To_String (Item.File_Name), Position.Line, Position.Column,
            Message);
      end Error;

   begin
      if Idle.Commands.Has_Aspect (Item.Aspects, "Server") then
         Error (Item.Position,
                "a server can't be built for the host target");
      end if;

      if Idle.Commands.Has_Aspect (Item.Aspects, "Replaceable") then
         Error (Item.Position,
                "a replaceable command can't be built for the host target");
      end if;

      if Item.Bound /= Null_Unbounded_String then
         Error (Item.Position,
                "a bounded type parameter can't be built for the host"
                & " target, which has no shell to pass its view");
      end if;

      for Placed of Signature loop
         declare
            Argument  : Idle.Syntax.Argument renames Placed.Argument;
            Declared  : constant Boolean :=
              Placed.Role = Null_Unbounded_String;
            Position  : constant Idle.Syntax.Source_Position :=
              (if Declared then Argument.Position else Item.Position);
            Subject   : constant String :=
              (if Declared then "argument " & To_String (Argument.Name)
               else "role " & To_String (Placed.Role));
            Type_Name : constant String := To_String (Argument.Of_Type.Name);
         begin
            if Placed.Stream = No_Stream then
               null;
            elsif Placed.Record_Name = Null_Unbounded_String then
               null;
            elsif Placed.Stream = Error_Stream then
               Error (Position,
                      Subject & ": the host target has no standard error"
                      & " that carries records");
            elsif Idle.Host_Backings.Find (Type_Name) = "" then
               Error (Position,
                      Subject & ": interface " & Type_Name
                      & " has no host backing, so its records can't be"
                      & " carried");
            end if;

            if Placed.Stream /= No_Stream then
               null;
            elsif Placed.System /= No_System_Cap then
               Error (Position,
                      Subject & ": the host target has no system caps");
            elsif Placed.Interrupt.Kind in Idle.Commands.Cap_Place then
               Error (Position,
                      Subject & ": the host target has no signal caps");
            elsif Argument.Mode /= In_Mode then
               Error (Position,
                      Subject & ": the host target has no out or in out"
                      & " arguments yet");
            elsif not Argument.Accepts.Is_Empty then
               Error (Position,
                      Subject & ": the host target has no lists of"
                      & " interfaces yet");
            elsif (Placed.Kind = Interface_Argument or else not Declared)
              and then Idle.Host_Backings.Find (Type_Name) = ""
            then
               Error (Position,
                      Subject & ": interface " & Type_Name
                      & " has no host backing"
                      & (if Idle.Host_Backings.Is_Loaded then ""
                         else " (there is no --host-backings file)"));
            end if;
         end;
      end loop;

      return Idle.Diagnostics.Error_Count = Errors_Before;
   end Check_Host;

   ------------
   -- Escape --
   ------------

   function Escape (Text : String) return String is
      Result : Unbounded_String;
   begin
      for Ch of Text loop
         if Ch = '\' then
            Append (Result, "\\");
         elsif Ch = Ada.Characters.Latin_1.LF then
            Append (Result, "\n");
         else
            Append (Result, Ch);
         end if;
      end loop;
      return To_String (Result);
   end Escape;

   ---------------------
   -- Generate_Client --
   ---------------------

   procedure Generate_Client
     (Item             : Idle.Syntax.Interface_Declaration;
      Output_Directory : String)
   is
      use all type Idle.Commands.Argument_Type;
      use all type Idle.Commands.Place_Kind;
      use all type Idle.Syntax.Parameter_Mode;

      F           : Syn.Factory.Factory;
      Name        : constant String := To_String (Item.Name) & "_Client";
      Client      : constant String := "Rose.Command_Line.Launch_Client.";
      Cap_Type    : constant String := "Rose.Capabilities.Capability";
      Null_Cap    : constant String := "Rose.Capabilities.Null_Capability";
      Signature   : constant Idle.Commands.Placed_Vectors.Vector :=
        Idle.Commands.Signature (Item);
      Replaceable : constant Boolean :=
        Idle.Commands.Has_Aspect (Item.Aspects, "Replaceable");

      Arguments   : Node_List;
      --  The statements that set the arguments, but for strings.
      Items       : Node_List;
      --  The statements that add the strings, in item order.
      Results     : Node_List;
      Spec_Context : Context_List;
      Body_Context : Context_List;
      Uses_Text   : Boolean := False;

      function Call_Node return not null Syn.Node_Access
      is (F.New_Name ("Launch_Call"));

      function Literal (Value : Natural) return not null Syn.Node_Access
      is (F.New_Integer_Literal (Long_Long_Long_Integer (Value)));

      function Ada_Type
        (Placed : Idle.Commands.Placed_Argument)
         return String;
      --  The type of the client's parameter for Placed.

      function Parameters return Syn.Node_Array;
      --  The parameters of Call, made again for each use, since a node
      --  goes in one place in a tree.

      procedure Statement
        (List      : in out Node_List;
         Procedure_Name : String;
         Arguments : Syn.Node_Array);
      --  Append a call of the Launch_Client procedure Procedure_Name.

      --------------
      -- Ada_Type --
      --------------

      function Ada_Type
        (Placed : Idle.Commands.Placed_Argument)
         return String
      is
      begin
         if Placed.Role /= Null_Unbounded_String then
            return Cap_Type;
         end if;

         case Placed.Kind is
            when Boolean_Argument     => return "Boolean";
            when Natural_Argument     => return "Natural";
            when Positive_Argument    => return "Positive";
            when String_Argument      =>
               return (if Placed.Argument.Mode = In_Mode then "String"
                       else "Rose.Command_Line.Text");
            when String_List_Argument =>
               return "Rose.Command_Line.String_List";
            when Interface_Argument | Other_Argument => return Cap_Type;
         end case;
      end Ada_Type;

      ----------------
      -- Parameters --
      ----------------

      function Parameters return Syn.Node_Array is
         List : Node_List;
      begin
         List.Append
           (F.New_Parameter ("Endpoint", F.New_Name (Cap_Type)));
         for Placed of Signature loop
            declare
               Argument : Idle.Syntax.Argument renames Placed.Argument;
               Is_Value : constant Boolean :=
                 Placed.Role = Null_Unbounded_String
                 and then Placed.Kind not in Interface_Argument
                                           | Other_Argument;
            begin
               List.Append
                 (F.New_Parameter
                    (To_String (Argument.Name),
                     F.New_Name (Ada_Type (Placed)),
                     (case Argument.Mode is
                         when In_Mode     => Syn.In_Mode,
                         when Out_Mode    => Syn.Out_Mode,
                         when In_Out_Mode => Syn.In_Out_Mode),
                     Default =>
                       (if Argument.Mode = In_Mode
                          and then Placed.Role = Null_Unbounded_String
                          and then Placed.Kind = Interface_Argument
                          and then Idle.Commands.Defaults_To_Null (Argument)
                        then F.New_Name (Null_Cap)
                        elsif Argument.Mode /= In_Mode
                          or else not Argument.Has_Default
                          or else not Is_Value
                        then null
                        elsif Placed.Kind = String_Argument
                        then F.New_String_Literal
                               (To_String (Argument.Default.Text))
                        else F.New_Name
                               (To_String (Argument.Default.Text)))));

               --  Which interface of a list the cap is for, 0 for the
               --  first (Rose ADR 0012, section 6).

               if Placed.Selector.Kind = Word_Place then
                  List.Append
                    (F.New_Parameter
                       (To_String (Argument.Name) & "_Selector",
                        F.New_Name ("Natural"),
                        Default => Literal (0)));
               end if;

               --  The Interrupt of the process that serves it, if the
               --  caller has it (Rose #1579).

               if Placed.Interrupt.Kind = Cap_Place then
                  List.Append
                    (F.New_Parameter
                       (To_String (Argument.Name) & "_Interrupt",
                        F.New_Name (Cap_Type),
                        Default => F.New_Name (Null_Cap)));
               end if;
            end;
         end loop;
         if Replaceable then
            List.Append
              (F.New_Parameter
                 ("Previous", F.New_Name (Cap_Type),
                  Default => F.New_Name (Null_Cap)));
            List.Append
              (F.New_Parameter
                 ("Saved", F.New_Name (Cap_Type),
                  Default => F.New_Name (Null_Cap)));
         end if;
         return List.To_Array;
      end Parameters;

      ---------------
      -- Statement --
      ---------------

      procedure Statement
        (List      : in out Node_List;
         Procedure_Name : String;
         Arguments : Syn.Node_Array)
      is
      begin
         List.Append
           (F.New_Call_Statement
              (F.New_Call (Client & Procedure_Name, Arguments)));
      end Statement;

   begin
      Spec_Context.Add ("Rose.Capabilities");
      Body_Context.Add ("Rose.Command_Line.Launch_Client");

      for Placed of Signature loop
         declare
            Argument_Name : constant String :=
              To_String (Placed.Argument.Name);
            Where         : Idle.Commands.Place renames Placed.Where;
            Answer        : Idle.Commands.Place renames Placed.Result;
            Value         : constant not null Syn.Node_Access :=
              F.New_Name (Argument_Name);

            function Launch_Name return not null Syn.Node_Access
            is (F.New_String_Literal (Idle.Commands.Launch_Name (Placed)));
            --  Its name in the launch call's manifest (Rose ADR 0052).

         begin
            --  An in string is a String, and needs nothing from
            --  Rose.Command_Line, whose String_List and Text the spec
            --  names only for a string list and an out string.

            if Placed.Role = Null_Unbounded_String
              and then (Placed.Kind = String_List_Argument
                        or else (Placed.Kind = String_Argument
                                 and then Placed.Argument.Mode /= In_Mode))
            then
               Spec_Context.Add ("Rose.Command_Line");
            end if;

            case Where.Kind is
               when No_Place =>
                  null;
               when Cap_Place =>
                  --  An interface argument that defaults to null is sent
                  --  only if it isn't null (idle#191).
                  Statement
                    (Arguments,
                     (if Placed.Role = Null_Unbounded_String
                        and then Placed.Argument.Mode = In_Mode
                        and then Placed.Kind = Interface_Argument
                        and then Idle.Commands.Defaults_To_Null
                                   (Placed.Argument)
                      then "Optional_Cap_Argument" else "Cap_Argument"),
                     [Call_Node, Launch_Name, Value]);
               when Word_Place =>
                  Statement
                    (Arguments,
                     (if Placed.Kind = Boolean_Argument
                      then "Boolean_Argument" else "Natural_Argument"),
                     [Call_Node, Launch_Name, Value]);
               when Item_Place =>
                  Statement (Items, "String_Argument",
                             [Call_Node, Launch_Name, Value]);
               when List_Place =>
                  Statement (Items, "String_List_Argument",
                             [Call_Node, Launch_Name, Value]);
            end case;

            if Placed.Selector.Kind = Word_Place then
               Statement
                 (Arguments, "Natural_Argument",
                  [Call_Node,
                   F.New_String_Literal
                     (Idle.Commands.Selector_Name (Placed)),
                   F.New_Name (Argument_Name & "_Selector")]);
            end if;

            if Placed.Interrupt.Kind = Cap_Place then
               Statement
                 (Arguments, "Optional_Cap_Argument",
                  [Call_Node,
                   F.New_String_Literal
                     (Idle.Commands.Interrupt_Name (Placed)),
                   F.New_Name (Argument_Name & "_Interrupt")]);
            end if;

            case Answer.Kind is
               when No_Place | List_Place =>
                  null;
               when Cap_Place =>
                  Results.Append
                    (F.New_Assignment
                       (F.New_Name (Argument_Name),
                        F.New_Call
                          (Client & "Cap_Result",
                           [Call_Node, Literal (Answer.Index)])));
               when Word_Place =>
                  Results.Append
                    (F.New_Assignment
                       (F.New_Name (Argument_Name),
                        (case Placed.Kind is
                            when Boolean_Argument =>
                              F.New_Call
                                (Client & "Boolean_Result",
                                 [Call_Node, Literal (Answer.Index)]),
                            when Positive_Argument =>
                              F.New_Call
                                ("Positive",
                                 [F.New_Call
                                    (Client & "Natural_Result",
                                     [Call_Node,
                                      Literal (Answer.Index)])]),
                            when others =>
                              F.New_Call
                                (Client & "Natural_Result",
                                 [Call_Node, Literal (Answer.Index)]))));
               when Item_Place =>
                  Uses_Text := True;
                  Results.Append
                    (F.New_Assignment
                       (F.New_Name (Argument_Name),
                        F.New_Call
                          ("Rose.Texts.To_Text",
                           [F.New_Call
                              (Client & "String_Result",
                               [Call_Node, Literal (Answer.Index)])])));
            end case;
         end;
      end loop;

      --  A replaceable server's Previous and Saved are sent only if they
      --  are needed (Rose ADR 0032).

      if Replaceable then
         Statement (Arguments, "Optional_Cap_Argument",
                    [Call_Node, F.New_String_Literal ("Previous"),
                     F.New_Name ("Previous")]);
         Statement (Arguments, "Optional_Cap_Argument",
                    [Call_Node, F.New_String_Literal ("Saved"),
                     F.New_Name ("Saved")]);
      end if;

      if Uses_Text then
         Body_Context.Add ("Rose.Texts");
      end if;

      Syn.Units.Write
        (F.New_Compilation_Unit
           (Context => Spec_Context.To_Array (F),
            Item    =>
              F.New_Package
                (Name, [F.New_Procedure ("Call", Parameters)])),
         Output_Directory);

      Syn.Units.Write
        (F.New_Compilation_Unit
           (Context => Body_Context.To_Array (F),
            Item    =>
              F.New_Package_Body
                (Name,
                 [F.New_Subprogram_Body
                    (Specification => F.New_Procedure ("Call", Parameters),
                     Declarations  =>
                       [F.New_Object
                          ("Launch_Call",
                           F.New_Name (Client & "Launch_Call"))],
                     Statements    =>
                       [F.New_Call_Statement
                          (F.New_Call
                             (Client & "Start",
                              [Call_Node, F.New_Name ("Endpoint")]))]
                       & Arguments.To_Array
                       & Items.To_Array
                       & [F.New_Call_Statement
                            (F.New_Call (Client & "Invoke", [Call_Node]))]
                       & Results.To_Array)])),
         Output_Directory);
   end Generate_Client;

   ----------------------
   -- Generate_Command --
   ----------------------

   procedure Generate_Command
     (Item             : Idle.Syntax.Interface_Declaration;
      Output_Directory : String;
      Target           : Idle.Targets.Target)
   is
      use all type Idle.Commands.Argument_Type;
      use all type Idle.Commands.Place_Kind;
      use all type Idle.Commands.Stream;
      use all type Idle.Commands.System_Cap;

      Host          : constant Boolean := Target = Host_Target;
      Launch        : constant String :=
        (if Host then "Rose.Command_Line.Host."
         else "Rose.Command_Line.Launch.");
      --  The package that the main receives its arguments from.
      F             : Syn.Factory.Factory;
      Name          : constant String := To_String (Item.Name);
      Main_Name     : constant String := Name & "_Main";
      Metadata_Name : constant String := Name & "_Metadata";
      Signature     : constant Idle.Commands.Placed_Vectors.Vector :=
        Idle.Commands.Signature (Item);
      Replaceable   : constant Boolean :=
        Idle.Commands.Has_Aspect (Item.Aspects, "Replaceable");

      Parameters    : Node_List;
      Declarations  : Node_List;
      Statements    : Node_List;
      Arguments     : Node_List;
      Line_Arguments : Node_List;
      --  The arguments of the call that gives the run-time system the
      --  command's name and arguments.
      Results       : Node_List;
      Flushes       : Node_List;
      --  The calls that flush the streams that carry records, once the
      --  command returns (Rose #1216).
      Instances     : Node_List;
      --  The instances of Rose.Typed_Streams for those streams, in the
      --  package Streams_Name.
      Streams_Name  : constant String := Name & "_Streams";
      Streams_Context : Context_List;
      Starts        : Node_List;
      --  The calls that start each input stream that carries records,
      --  which reads its list's header.
      Bindings      : Node_List;
      --  After those, the calls that need a header: finding each field of
      --  T, starting an output stream of T like its input, and setting a
      --  bound's view (idle#142).
      Type_Parameter : constant String := To_String (Item.Type_Parameter);
      Generic_Input  : constant String :=
        Idle.Commands.Standard_Input_Of (Item);
      --  The input stream that carries Type_Parameter.
      Bound_View     : constant String :=
        (if Item.Bound = Null_Unbounded_String then ""
         else Idle.Names.Simple_Name (To_String (Item.Bound)) & "_View");
      --  The instance of Rose.Lists.Any.Views for the bound.
      Serve         : Node_List;
      --  For a server, the call that serves after the reply.
      Named_Adds    : Node_List;
      --  For a replaceable server, the calls that name each cap that it
      --  is given, for a restore (Rose ADR 0032, section 10), and for
      --  Rose.Replacement.Arguments.
      Prelude       : Node_List;
      --  For a replaceable server, the calls that give its caps to
      --  Rose.Replacement.Arguments, which takes any that the caller left
      --  null from the version it replaces (Rose #901). They come before
      --  anything uses the caps.
      System_Args   : Node_List;
      Declares      : Node_List;
      --  The calls that declare the names of the launch call, before
      --  Receive binds them (Rose ADR 0052).
      Spec_Context  : Context_List;
      Main_Context  : Context_List;
      Lines         : Unbounded_String;
      Categorised   : Idle.Syntax.String_Vectors.Vector;
      --  The roles whose category the metadata already has.

      function Call_Node return not null Syn.Node_Access
      is (F.New_Name ("Call"));

      function Literal (Value : Natural) return not null Syn.Node_Access
      is (F.New_Integer_Literal (Long_Long_Long_Integer (Value)));

      Package_Item : Idle.Syntax.Interface_Declaration;
      Found        : constant Boolean :=
        Idle.Hierarchy.Find
          (Item, Idle.Commands.Package_Name (Item), Package_Item);
      pragma Assert (Found);

      function Detail (Aspect_Name : String) return String
      is (if Idle.Commands.Has_Aspect (Item.Aspects, Aspect_Name)
          then Idle.Commands.Aspect (Item.Aspects, Aspect_Name)
          else Idle.Commands.Detail (Package_Item, Aspect_Name));
      --  A detail of the command, which can override its package's.

      Registered : constant String :=
        Idle.Commands.Aspect
          (Item.Aspects, "Name",
           Idle.Names.Key (Idle.Commands.Simple_Name (Name)));

      procedure Add_Value (Placed : Idle.Commands.Placed_Argument);
      --  Pass the scalar, string or list argument Placed to the command,
      --  and, if it is out or in out, send its value back as a result.

      function Fill (Text : String) return String;
      --  Text, with {command} replaced by the registered name.

      procedure Line (Key, Value : String);
      --  Add a line to the metadata, unless Value is empty.

      procedure Write_Host_Main;
      --  Write the main for the host target: Receive binds the command
      --  line by the metadata, the arguments are opened, and the command
      --  is called; Fail reports Command_Failed, and Stopped, which
      --  Receive raises once it has said why the command shouldn't run,
      --  ends the main quietly.

      ---------------
      -- Add_Value --
      ---------------

      procedure Add_Value (Placed : Idle.Commands.Placed_Argument) is
         use all type Idle.Syntax.Parameter_Mode;
         Argument      : Idle.Syntax.Argument renames Placed.Argument;
         Argument_Name : constant String := To_String (Argument.Name);
         Last_Name     : constant String := Argument_Name & "_Last";
         Where         : Idle.Commands.Place renames Placed.Where;
         Answer        : Idle.Commands.Place renames Placed.Result;
         Kind          : constant Idle.Commands.Argument_Type := Placed.Kind;
         Ada_Type      : constant String :=
           (case Kind is
               when Boolean_Argument     => "Boolean",
               when Natural_Argument     => "Natural",
               when Positive_Argument    => "Positive",
               when String_Argument      =>
                 (if Has_Objects (Target) and then Argument.Mode /= In_Mode
                  then "Rose.Command_Line.Text"
                  else "String"),
               when String_List_Argument => "Rose.Command_Line.String_List",
               when Interface_Argument | Other_Argument => "");
         Mode          : constant Syn.Parameter_Mode :=
           (case Argument.Mode is
               when In_Mode     => Syn.In_Mode,
               when Out_Mode    => Syn.Out_Mode,
               when In_Out_Mode => Syn.In_Out_Mode);
         Value         : Syn.Node_Access := null;

         function Text return not null Syn.Node_Access
         is (F.New_Call
               (Argument_Name,
                [F.New_Binary (Literal (1), "..", F.New_Name (Last_Name))]));
         --  The text of a string result.

      begin
         if Where.Kind /= No_Place then
            case Kind is
               when Boolean_Argument =>
                  Value := F.New_Call
                    (Launch & "Boolean_Argument",
                     [Call_Node, Literal (Where.Index)]);
               when Natural_Argument =>
                  Value := F.New_Call
                    (Launch & "Natural_Argument",
                     [Call_Node, Literal (Where.Index)]);
               when Positive_Argument =>
                  Value := F.New_Call
                    ("Positive",
                     [F.New_Call
                        (Launch & "Natural_Argument",
                         [Call_Node, Literal (Where.Index)])]);
               when String_Argument =>
                  Value := F.New_Call
                    (Launch & "String_Argument",
                     [Call_Node, Literal (Where.Index)]);
               when String_List_Argument =>
                  Value := F.New_Call
                    (Launch & "String_List_Argument",
                     [Call_Node, Literal (Where.Index),
                      Literal (Where.Count)]);
                  Spec_Context.Add ("Rose.Command_Line");
               when Interface_Argument | Other_Argument =>
                  raise Program_Error;
            end case;
         end if;

         Parameters.Append
           (F.New_Parameter
              (Argument_Name, F.New_Name (Ada_Type), Mode,
               Default =>
                 (if Argument.Mode /= In_Mode or else not Argument.Has_Default
                  then null
                  elsif Kind = String_Argument
                  then F.New_String_Literal
                         (To_String (Argument.Default.Text))
                  else F.New_Name (To_String (Argument.Default.Text)))));

         if Argument.Mode = In_Mode then
            Arguments.Append (F.New_Named (Argument_Name, Value));
            return;
         end if;

         --  An out value is a local of the main, passed to the command and
         --  then sent back in the reply.

         if Kind = String_Argument and then Has_Objects (Target) then
            --  A text, sent back as a string.
            Main_Context.Add ("Rose.Texts");
            Spec_Context.Add ("Rose.Command_Line");
            Declarations.Append
              (F.New_Object
                 (Argument_Name, F.New_Name ("Rose.Command_Line.Text")));
            Arguments.Append
              (F.New_Named (Argument_Name, F.New_Name (Argument_Name)));
            Results.Append
              (F.New_Call_Statement
                 (F.New_Call
                    (Launch & "String_Result",
                     [Call_Node, Literal (Answer.Index),
                      F.New_Call
                        ("Rose.Texts.To_String",
                         [F.New_Name (Argument_Name)])])));
         elsif Kind = String_Argument then
            Parameters.Append
              (F.New_Parameter
                 (Last_Name, F.New_Name ("Natural"), Syn.Out_Mode));
            Declarations.Append
              (F.New_Object
                 (Argument_Name,
                  F.New_Call
                    ("String",
                     [F.New_Binary
                        (Literal (1), "..",
                         F.New_Name (Launch & "Max_Result_Length"))])));
            Declarations.Append
              (F.New_Object (Last_Name, F.New_Name ("Natural")));
            Arguments.Append
              (F.New_Named (Argument_Name, F.New_Name (Argument_Name)));
            Arguments.Append
              (F.New_Named (Last_Name, F.New_Name (Last_Name)));
            Results.Append
              (F.New_Call_Statement
                 (F.New_Call
                    (Launch & "String_Result",
                     [Call_Node, Literal (Answer.Index), Text])));
         else
            Declarations.Append
              (F.New_Object (Argument_Name, F.New_Name (Ada_Type)));
            Arguments.Append
              (F.New_Named (Argument_Name, F.New_Name (Argument_Name)));
            Results.Append
              (F.New_Call_Statement
                 (F.New_Call
                    (Launch
                     & (if Kind = Boolean_Argument then "Boolean_Result"
                        else "Natural_Result"),
                     [Call_Node, Literal (Answer.Index),
                      F.New_Name (Argument_Name)])));
         end if;
      end Add_Value;

      ----------
      -- Fill --
      ----------

      function Fill (Text : String) return String is
         Marker : constant String := "{command}";
         Result : Unbounded_String := To_Unbounded_String (Text);
         Index  : Natural;
      begin
         loop
            Index := Ada.Strings.Unbounded.Index (Result, Marker);
            exit when Index = 0;
            Replace_Slice (Result, Index, Index + Marker'Length - 1,
                           Registered);
         end loop;
         return To_String (Result);
      end Fill;

      ----------
      -- Line --
      ----------

      procedure Line (Key, Value : String) is
      begin
         if Value /= "" then
            Append (Lines, Key & " " & Escape (Value)
                    & Ada.Characters.Latin_1.LF);
         end if;
      end Line;

      ---------------------
      -- Write_Host_Main --
      ---------------------

      procedure Write_Host_Main is
      begin
         Syn.Units.Write
           (F.New_Compilation_Unit
              (Context => Main_Context.To_Array (F),
               Item    =>
                 F.New_Subprogram_Body
                   (Specification => F.New_Procedure (Main_Name),
                    Declarations  =>
                      [F.New_Object
                         ("Call", F.New_Name (Launch & "Launch_Call"))]
                      & Declarations.To_Array,
                    Statements    =>
                      [F.New_Call_Statement
                         (F.New_Call
                            (Launch & "Receive",
                             [Call_Node,
                              F.New_Name (Metadata_Name & ".Text")]))]
                      & Statements.To_Array
                      & Starts.To_Array
                      & Bindings.To_Array
                      & [F.New_Call_Statement
                           (if Arguments.To_Array'Length = 0
                            then F.New_Name (Name)
                            else F.New_Call (Name, Arguments.To_Array))]
                      & Flushes.To_Array
                      & [F.New_Call_Statement
                           (F.New_Call (Launch & "Complete", [Call_Node]))],
                    Handlers      =>
                      [F.New_Handler
                         (Statements =>
                            [F.New_Call_Statement
                               (F.New_Call
                                  (Launch & "Fail",
                                   [Call_Node, F.New_Name ("E")]))],
                          Exceptions =>
                            [F.New_Name
                               ("Rose.Command_Line.Command_Failed")],
                          Choice     => "E"),
                       F.New_Handler
                         (Statements => [F.New_Null_Statement],
                          Exceptions =>
                            [F.New_Name (Launch & "Stopped")])])),
            Output_Directory);
      end Write_Host_Main;

   begin
      if Host and then not Check_Host (Item, Signature) then
         return;
      end if;

      --  The metadata, which the shell's registry reads at install time.

      Line ("rose-command", "1");
      Line ("command", Name);
      Line ("name", Registered);
      Line ("package", Idle.Commands.Package_Name (Item));
      Line ("title",
            Idle.Commands.Aspect
              (Package_Item.Aspects, "Title",
               Idle.Commands.Package_Name (Item)));
      Line ("version",
            (if Detail ("Version") = "" then "0.0.0"
             else Detail ("Version")));
      Line ("copyright", Detail ("Copyright"));
      Line ("authors", Detail ("Authors"));
      Line ("license", Idle.Commands.Detail (Package_Item, "License"));
      Line ("help-footer",
            Fill (Idle.Commands.Detail (Package_Item, "Help_Footer")));
      Line ("summary",
            Idle.Commands.Aspect
              (Item.Aspects, "Summary", Name & " (no summary)"));
      Line ("description", Idle.Commands.Aspect (Item.Aspects, "Description"));
      if Idle.Commands.Is_Transient (Item) then
         Line ("transient", "true");
      end if;
      for Parent of Item.Parents loop
         Line ("role", Parent);
      end loop;

      --  The type parameter, and its bound named by its interface, so
      --  that the shell can find the view to pass (idle#142).

      if Type_Parameter /= "" then
         declare
            Declaring : Idle.Syntax.Interface_Declaration;
            Found     : Idle.Syntax.Type_Declaration;
         begin
            Line ("parameter",
                  Type_Parameter
                  & (if Item.Bound /= Null_Unbounded_String
                       and then Idle.Commands.Find_Record
                                  (Item, To_String (Item.Bound),
                                   Declaring, Found)
                     then " " & To_String (Declaring.Name) & "."
                          & To_String (Found.Name)
                     else ""));
         end;
      end if;

      --  A type parameter is Rose.Lists.Any, which reads any record
      --  through its list's field table, and a bound adds the function
      --  that reads one through its view (idle#142).

      if Type_Parameter /= "" then
         Streams_Context.Add ("Rose.Lists.Any");
         Instances.Append
           (F.New_Raw
              ("package " & Type_Parameter & " renames Rose.Lists.Any;"));
      end if;

      if Bound_View /= "" then
         declare
            LF        : constant Character := Ada.Characters.Latin_1.LF;
            Declaring : Idle.Syntax.Interface_Declaration;
            Found     : Idle.Syntax.Type_Declaration;
            Is_Record : constant Boolean :=
              Idle.Commands.Find_Record
                (Item, To_String (Item.Bound), Declaring, Found);
            Codecs    : constant String :=
              "Rose.Interfaces."
              & Idle.Names.Ada_Name (To_String (Declaring.Name));
            Target    : constant String :=
              Codecs & "." & To_String (Found.Name);
         begin
            pragma Assert (Is_Record);
            Streams_Context.Add ("Rose.Lists.Any.Views");
            Streams_Context.Add (Codecs);
            Instances.Append
              (F.New_Raw
                 ("package " & Bound_View & " is" & LF
                  & "  new Rose.Lists.Any.Views" & LF
                  & "    (Target         => " & Target & "," & LF
                  & "     Fields         => " & Target & "_Fields," & LF
                  & "     Encoded_Length => " & Codecs
                  & ".Encoded_Length," & LF
                  & "     Encode         => " & Codecs & ".Encode," & LF
                  & "     Decode         => " & Codecs & ".Decode);"));
            Instances.Append
              (F.New_Raw
                 ("function To_" & To_String (Found.Name) & LF
                  & "  (Position : " & Type_Parameter & ".Cursor)" & LF
                  & "   return " & Target & LF
                  & "   renames " & Bound_View & ".To_Target;"));
         end;
      end if;

      for Placed of Signature loop
         declare
            use all type Idle.Syntax.Parameter_Mode;
            Argument      : Idle.Syntax.Argument renames Placed.Argument;
            Argument_Name : constant String := To_String (Argument.Name);
            Where         : Idle.Commands.Place renames Placed.Where;
            Answer        : Idle.Commands.Place renames Placed.Result;
            Type_Name     : constant String :=
              To_String (Argument.Of_Type.Name);
            Carried          : constant String :=
              (if Placed.Stream /= No_Stream
               then To_String (Placed.Record_Name)
               elsif Placed.Kind = Interface_Argument
               then To_String (Argument.Carries)
               else "");
            --  What a stream carries: a record, or the type parameter
            --  (Rose #1216, idle#142).
            Is_Generic       : constant Boolean :=
              Carried /= ""
              and then Type_Parameter /= ""
              and then Idle.Names.Key (Carried)
                         = Idle.Names.Key (Type_Parameter);
            Is_Code_Point    : constant Boolean :=
              not Is_Generic and then Idle.Commands.Is_Code_Point (Carried);
            --  A stream of the built-in element Code_Point, whose list has
            --  no header and no type id (idle#177).
            Record_Interface : Idle.Syntax.Interface_Declaration;
            Record_Type      : Idle.Syntax.Type_Declaration;
            Typed            : constant Boolean :=
              Carried /= ""
              and then (Is_Generic
                        or else Is_Code_Point
                        or else Idle.Commands.Find_Record
                                  (Item, Carried,
                                   Record_Interface, Record_Type));
            Is_Input         : constant Boolean :=
              (if Placed.Stream /= No_Stream
               then Placed.Stream = Input_Stream
               else Idle.Commands.Is_Input_Stream (Item, Argument));

            function Carried_Text return String
            is (if Is_Generic then Type_Parameter
                elsif Is_Code_Point then "Code_Point"
                else To_String (Record_Interface.Name) & "."
                     & To_String (Record_Type.Name) & " "
                     & Idle.Endpoints.Image
                         (Idle.Endpoints.Record_Id
                            (Record_Interface, Record_Type)));
            --  What a stream carries, for the metadata: the type
            --  parameter, Code_Point, or the record's name and type id,
            --  so that the shell can check a pipeline before it runs.

            function Record_Line return String
            is (if Typed then " " & Carried_Text else "");
            --  For a stream that carries records, the record's name and
            --  type id after the stream in the metadata, so that the
            --  shell can check a pipeline before it runs (Rose #1216).

            function Client_Unit return String
            is ("Rose.Interfaces." & Idle.Names.Ada_Name (Type_Name)
                & ".Client");

            function Client_Type return String
            is (Client_Unit & "." & Idle.Names.Simple_Name (Type_Name)
                & "_Client");

            function Object_Unit return String
            is ("Rose.Interfaces." & Idle.Names.Ada_Name (Type_Name));

            function Object_Class return not null Syn.Node_Access
            is (F.New_Attribute
                  (F.New_Name
                     (Object_Unit & "." & Idle.Names.Simple_Name (Type_Name)
                      & "_Object"),
                   "Class"));
            --  For the user target, the type of the command's parameter:
            --  an attribute of the name, so that the name can break
            --  before a dot.

            function Cap_Argument return not null Syn.Node_Access
            is (F.New_Call
                  (Launch & "Cap_Argument",
                   [Call_Node, Literal (Where.Index)]));

            function Named_Cap
              (Cap_Name : String)
               return not null Syn.Node_Access
            is (if Replaceable
                then F.New_Call
                       ("Restore_Caps.Cap",
                        [F.New_String_Literal (Cap_Name)])
                else Cap_Argument);
            --  The cap of the argument called Cap_Name. A replaceable
            --  server uses it as Rose.Replacement.Arguments gave it, which
            --  is the old version's if the caller left it null.

            procedure Return_Cap;
            --  Pass the command a cap to set, and send it back as the
            --  result. A server sets it to its own interface cap, which
            --  it could not open as a client before it serves.

            procedure Use_Role;
            --  Give the role member's cap to the run-time system, with the
            --  name the launch call gives it (Rose ADR 0045, section 6).
            --  The run-time system keeps the members it knows, such as the
            --  standard streams, and ignores the rest, so a new role needs
            --  no change here. A host program has no launch call.

            procedure Use_Client;
            --  Pass the cap of the argument to the command as a client of
            --  its interface. An argument that defaults to Standard_Input
            --  is passed the cap of its stream's subprogram, as the role
            --  is, so the client is opened from that (idle#52).

            procedure Use_Backing;
            --  For the host target, pass the argument or role member to
            --  the command as an object of its interface's host backing,
            --  opened with the text the user gave for it, or "".

            procedure Use_Field;
            --  Pass a field of T to the command, found by the name given
            --  in the header of the input stream that carries T. A name
            --  that isn't there fails the command before it runs.

            procedure Use_View;
            --  Give the bound's view, which the shell passes as a string
            --  of field names, to the input stream that carries T, whose
            --  header it is resolved against.

            procedure Use_Typed_Stream;
            --  Pass the stream that carries records to the command as a
            --  Writer or Reader of its instance of Rose.Typed_Streams,
            --  made over a client of the stream's cap, or over the host
            --  backing of standard input or output for the host target.
            --  A Writer is flushed when the command returns, and not if
            --  it fails (Rose #1216).

            procedure Use_Client_List;
            --  For the user target, pass the cap of an argument whose type
            --  is a list of interfaces as a client of the one its selector
            --  names, through an access to the first one's Object'Class
            --  (Rose ADR 0012, section 6). There is an aliased client of
            --  each interface, and the selector chooses which is opened.
            --  A selector out of range raises Constraint_Error, which fails
            --  the launch.

            ----------------
            -- Return_Cap --
            ----------------

            procedure Return_Cap is
               Cap_Type : constant String := "Rose.Capabilities.Capability";
            begin
               Spec_Context.Add ("Rose.Capabilities");
               Main_Context.Add ("Rose.Capabilities");
               Declarations.Append
                 (F.New_Object (Argument_Name, F.New_Name (Cap_Type)));
               Arguments.Append
                 (F.New_Named (Argument_Name, F.New_Name (Argument_Name)));
               Parameters.Append
                 (F.New_Parameter
                    (Argument_Name, F.New_Name (Cap_Type), Syn.Out_Mode));
               Results.Append
                 (F.New_Call_Statement
                    (F.New_Call
                       (Launch & "Cap_Result",
                        [Call_Node, Literal (Answer.Index),
                         F.New_Name (Argument_Name)])));
            end Return_Cap;

            -----------------
            -- Use_Backing --
            -----------------

            procedure Use_Backing is
               Backing : constant String :=
                 Idle.Host_Backings.Find (Type_Name);
               Unit    : constant String :=
                 Idle.Host_Backings.Unit_Of (Backing);
            begin
               Spec_Context.Add (Object_Unit);
               Main_Context.Add (Unit);
               Declarations.Append
                 (F.New_Object (Argument_Name, F.New_Name (Backing)));
               declare
                  Given : constant Syn.Node_Access :=
                    F.New_Call
                      (Launch & "Interface_Argument",
                       [Call_Node, Literal (Where.Index)]);
                  Open  : constant Syn.Node_Access :=
                    F.New_Call_Statement
                      (F.New_Call
                         (Unit & ".Open",
                          [F.New_Name (Argument_Name), Given]));
               begin
                  --  An argument that defaults to null and isn't given
                  --  has the text "", and its backing isn't opened
                  --  (idle#191).
                  if Idle.Commands.Defaults_To_Null (Argument) then
                     Statements.Append
                       (F.New_If
                          (Condition =>
                             F.New_Binary
                               (F.New_Call
                                  (Launch & "Interface_Argument",
                                   [Call_Node, Literal (Where.Index)]),
                                "/=", F.New_String_Literal ("")),
                           Then_Part => [Open]));
                  else
                     Statements.Append (Open);
                  end if;
               end;
               Arguments.Append
                 (F.New_Named (Argument_Name, F.New_Name (Argument_Name)));
               Parameters.Append
                 (F.New_Parameter
                    (Argument_Name, Object_Class, Syn.In_Out_Mode));
            end Use_Backing;

            ----------------
            -- Use_Client --
            ----------------

            procedure Use_Client is
            begin
               if Host then
                  Use_Backing;
                  return;
               elsif Target = User_Target then
                  Spec_Context.Add (Object_Unit);
               else
                  Spec_Context.Add (Client_Unit);
               end if;
               Main_Context.Add (Client_Unit);
               Declarations.Append
                 (F.New_Object (Argument_Name, F.New_Name (Client_Type)));
               Statements.Append
                 (F.New_Call_Statement
                    (F.New_Call
                       (Client_Unit
                        & (if Idle.Commands.Is_Stream_Argument
                                (Item, Argument)
                           then ".Open_Cap_Set" else ".Open"),
                        [F.New_Name (Argument_Name),
                         (if Idle.Commands.Is_Stream_Argument
                               (Item, Argument)
                          then Cap_Argument
                          else Named_Cap (Argument_Name))])));
               Arguments.Append
                 (F.New_Named (Argument_Name, F.New_Name (Argument_Name)));
               if not Idle.Commands.Is_Stream_Argument (Item, Argument)
               then
                  Named_Adds.Append
                    (F.New_Call_Statement
                       (F.New_Call
                          ("Given.Add",
                           [F.New_String_Literal (Argument_Name),
                            Cap_Argument])));
               end if;
               if Has_Objects (Target) then
                  Parameters.Append
                    (F.New_Parameter
                       (Argument_Name, Object_Class,
                        Syn.In_Out_Mode));
               else
                  Parameters.Append
                    (F.New_Parameter
                       (Argument_Name, F.New_Name (Client_Type)));
               end if;
            end Use_Client;

            ---------------------
            -- Use_Client_List --
            ---------------------

            procedure Use_Client_List is
               Access_Name : constant String := Argument_Name & "_Access";
               Names       : Idle.Syntax.String_Vectors.Vector;
               Choice      : Syn.Node_Access :=
                 F.New_Raise
                   (F.New_Name ("Constraint_Error"),
                    F.New_String_Literal
                      (Argument_Name & ": no such interface in its list"));

               function Selector return not null Syn.Node_Access
               is (F.New_Call
                     (Launch & "Natural_Argument",
                      [Call_Node, Literal (Placed.Selector.Index)]));

            begin
               Names.Append (Type_Name);
               for Other of Argument.Accepts loop
                  Names.Append (Other);
               end loop;

               Spec_Context.Add (Object_Unit);
               Declarations.Append
                 (F.New_Access_Type
                    (Access_Name, Object_Class, Is_All => True));

               for Index in Names.First_Index .. Names.Last_Index loop
                  declare
                     Each_Name : constant String := Names (Index);
                     Unit      : constant String :=
                       "Rose.Interfaces." & Idle.Names.Ada_Name (Each_Name)
                       & ".Client";
                     Local     : constant String :=
                       Argument_Name & "_"
                       & Idle.Names.Simple_Name (Each_Name);
                  begin
                     Main_Context.Add (Unit);
                     Declarations.Append
                       (F.New_Object
                          (Local,
                           F.New_Name
                             (Unit & "."
                              & Idle.Names.Simple_Name (Each_Name)
                              & "_Client"),
                           Is_Aliased => True));
                  end;
               end loop;

               Declarations.Append
                 (F.New_Object (Argument_Name, F.New_Name (Access_Name)));

               --  The choice is built from the last interface back, so
               --  that the first is tested first.

               for Index in reverse Names.First_Index .. Names.Last_Index loop
                  declare
                     Each_Name : constant String := Names (Index);
                     Unit      : constant String :=
                       "Rose.Interfaces." & Idle.Names.Ada_Name (Each_Name)
                       & ".Client";
                     Local     : constant String :=
                       Argument_Name & "_"
                       & Idle.Names.Simple_Name (Each_Name);
                     From_Set  : constant Boolean :=
                       Index = Names.First_Index
                       and then Idle.Commands.Is_Stream_Argument
                                  (Item, Argument);
                     --  Standard_Input, as the first interface, is passed
                     --  the cap of its stream's subprogram (idle#52).
                  begin
                     Choice :=
                       F.New_If
                         (Condition =>
                            F.New_Binary
                              (Selector, "=",
                               Literal (Index - Names.First_Index)),
                          Then_Part =>
                            [F.New_Call_Statement
                               (F.New_Call
                                  (Unit
                                   & (if From_Set then ".Open_Cap_Set"
                                      else ".Open"),
                                   [F.New_Name (Local),
                                    (if From_Set then Cap_Argument
                                     else Named_Cap (Argument_Name))])),
                             F.New_Assignment
                               (F.New_Name (Argument_Name),
                                F.New_Attribute
                                  (F.New_Name (Local), "Access"))],
                          Else_Part => [Choice]);
                  end;
               end loop;

               Statements.Append (Choice);
               Arguments.Append
                 (F.New_Named
                    (Argument_Name, F.New_Name (Argument_Name & ".all")));
               if not Idle.Commands.Is_Stream_Argument (Item, Argument)
               then
                  Named_Adds.Append
                    (F.New_Call_Statement
                       (F.New_Call
                          ("Given.Add",
                           [F.New_String_Literal (Argument_Name),
                            Cap_Argument])));
               end if;
               Parameters.Append
                 (F.New_Parameter
                    (Argument_Name, Object_Class, Syn.In_Out_Mode));
            end Use_Client_List;

            ---------------
            -- Use_Field --
            ---------------

            procedure Use_Field is
               Field_Type : constant String :=
                 Streams_Name & "." & Type_Parameter & ".Field";
            begin
               Spec_Context.Add (Streams_Name);
               Main_Context.Add (Streams_Name);
               Declarations.Append
                 (F.New_Object (Argument_Name, F.New_Name (Field_Type)));
               Bindings.Append
                 (F.New_Assignment
                    (F.New_Name (Argument_Name),
                     F.New_Call
                       (Streams_Name & "." & Type_Parameter & ".Find",
                        [F.New_Name (Generic_Input),
                         F.New_Call
                           (Launch & "String_Argument",
                            [Call_Node, Literal (Where.Index)])])));
               Arguments.Append
                 (F.New_Named (Argument_Name, F.New_Name (Argument_Name)));
               Parameters.Append
                 (F.New_Parameter (Argument_Name, F.New_Name (Field_Type)));
            end Use_Field;

            --------------
            -- Use_Role --
            --------------

            procedure Use_Role is
            begin
               --  A library role's directory is named by its package, and
               --  not by the role (Rose ADR 0062, section 4).

               if not Host and then Placed.Library /= Null_Unbounded_String
               then
                  Statements.Append
                    (F.New_Call_Statement
                       (F.New_Call
                          (Launch & "Use_Library",
                           [Call_Node,
                            F.New_String_Literal
                              (To_String (Placed.Library)),
                            Literal (Where.Index)])));
               elsif not Host then
                  Statements.Append
                    (F.New_Call_Statement
                       (F.New_Call
                          (Launch & "Use_Role",
                           [Call_Node,
                            F.New_String_Literal
                              (Idle.Commands.Launch_Name (Placed)),
                            Literal (Where.Index)])));
               end if;
            end Use_Role;

            ----------------------
            -- Use_Typed_Stream --
            ----------------------

            procedure Use_Typed_Stream is
               LF          : constant Character := Ada.Characters.Latin_1.LF;
               Is_Role     : constant Boolean := Placed.Stream /= No_Stream;
               Client_Name : constant String := Argument_Name & "_Client";
               Instance    : constant String :=
                 Streams_Name & "."
                 & (if Is_Generic then Type_Parameter else Argument_Name);
               Stream_Type : constant String :=
                 Instance & (if Is_Input then ".Cursor" else ".Writer");
            begin
               if Is_Code_Point then

                  --  A stream of Code_Point is Rose.Lists.Code_Points,
                  --  which packs it as UTF-8 (idle#177).

                  Streams_Context.Add ("Rose.Lists.Code_Points");
                  Instances.Append
                    (F.New_Raw
                       ("package " & Argument_Name
                        & " renames Rose.Lists.Code_Points;"));
               elsif not Is_Generic then
                  declare
                     Codecs  : constant String :=
                       "Rose.Interfaces."
                       & Idle.Names.Ada_Name
                           (To_String (Record_Interface.Name));
                     Element : constant String :=
                       Codecs & "." & To_String (Record_Type.Name);
                  begin
                     Streams_Context.Add ("Rose.Lists.Typed");
                     Streams_Context.Add (Codecs);
                     Instances.Append
                       (F.New_Raw
                          ("package " & Argument_Name & " is" & LF
                           & "  new Rose.Lists.Typed" & LF
                           & "    (Element_Type   => " & Element & ","
                           & LF
                           & "     Type_Id        => " & Element
                           & "_Type_Id," & LF
                           & "     Fields         => " & Element
                           & "_Fields," & LF
                           & "     Encoded_Length => " & Codecs
                           & ".Encoded_Length," & LF
                           & "     Encode         => " & Codecs
                           & ".Encode," & LF
                           & "     Decode         => " & Codecs
                           & ".Decode);"));
                  end;
               end if;

               Spec_Context.Add (Streams_Name);
               Main_Context.Add (Streams_Name);

               if Host then
                  declare
                     Backing : constant String :=
                       Idle.Host_Backings.Find (Type_Name);
                     Unit    : constant String :=
                       Idle.Host_Backings.Unit_Of (Backing);
                  begin
                     Main_Context.Add (Unit);
                     Declarations.Append
                       (F.New_Object
                          (Client_Name, F.New_Name (Backing),
                           Is_Aliased => True));
                     Statements.Append
                       (F.New_Call_Statement
                          (F.New_Call
                             (Unit & ".Open",
                              [F.New_Name (Client_Name),
                               (if Is_Role then F.New_String_Literal ("")
                                else F.New_Call
                                       (Launch & "Interface_Argument",
                                        [Call_Node,
                                         Literal (Where.Index)]))])));
                  end;
               else
                  Main_Context.Add (Client_Unit);
                  Declarations.Append
                    (F.New_Object
                       (Client_Name, F.New_Name (Client_Type),
                        Is_Aliased => True));
                  Statements.Append
                    (F.New_Call_Statement
                       (F.New_Call
                          (Client_Unit & ".Open_Cap_Set",
                           [F.New_Name (Client_Name), Cap_Argument])));
               end if;

               Declarations.Append
                 (F.New_Object
                    (Argument_Name,
                     F.New_Call
                       (Stream_Type,
                        [F.New_Attribute (F.New_Name (Client_Name), "Access"),
                         F.New_Name (Instance & ".Default_Capacity")])));
               Arguments.Append
                 (F.New_Named (Argument_Name, F.New_Name (Argument_Name)));
               Parameters.Append
                 (F.New_Parameter
                    (Argument_Name, F.New_Name (Stream_Type),
                     Syn.In_Out_Mode));

               if Is_Input then
                  Starts.Append
                    (F.New_Call_Statement
                       (F.New_Name (Argument_Name & ".Start")));
               else
                  if Is_Generic then
                     Bindings.Append
                       (F.New_Call_Statement
                          (F.New_Call
                             (Argument_Name & ".Start",
                              [F.New_Named
                                 ("Like", F.New_Name (Generic_Input))])));
                  end if;
                  Flushes.Append
                    (F.New_Call_Statement
                       (F.New_Name (Argument_Name & ".Flush")));
               end if;
            end Use_Typed_Stream;

            --------------
            -- Use_View --
            --------------

            procedure Use_View is
            begin
               Main_Context.Add (Streams_Name);
               Bindings.Append
                 (F.New_Call_Statement
                    (F.New_Call
                       (Streams_Name & "." & Bound_View & ".Set",
                        [F.New_Name (Generic_Input),
                         F.New_Call
                           (Launch & "String_Argument",
                            [Call_Node, Literal (Where.Index)])])));
            end Use_View;

         begin
            if Placed.Stream /= No_Stream then
               Line ("stream",
                     (case Placed.Stream is
                         when Input_Stream  => "input",
                         when Output_Stream => "output",
                         when Error_Stream  => "error",
                         when No_Stream     => "")
                     & Natural'Image (Where.Index) & Record_Line);
               Line ("member",
                     Idle.Commands.Launch_Name (Placed)
                     & Natural'Image (Where.Index));

               --  A host program's standard streams are its process's,
               --  and one that carries records is passed to the command,
               --  and not to the run-time system, whose standard streams
               --  carry text.

               if Typed then
                  Use_Typed_Stream;
               else
                  Use_Role;
               end if;

            elsif Placed.System /= No_System_Cap then
               Line ("system",
                     (case Placed.System is
                         when Create_Endpoint_Cap => "create-endpoint",
                         when Delete_Cap          => "delete-cap",
                         when Rescind_Cap         => "rescind-cap",
                         when Handle_Signal_Cap   => "handle-signal",
                         when No_System_Cap       => "")
                     & Natural'Image (Where.Index));
               Line ("member",
                     Idle.Commands.Launch_Name (Placed)
                     & Natural'Image (Where.Index));
               Use_Role;
               declare
                  System_Name : constant String :=
                    (case Placed.System is
                        when Create_Endpoint_Cap => "Create_Endpoint",
                        when Delete_Cap          => "Delete_Cap",
                        when Rescind_Cap         => "Rescind_Cap",
                        when Handle_Signal_Cap   => "Handle_Signal",
                        when No_System_Cap       => "");
               begin
                  System_Args.Append
                    (F.New_Named (System_Name, Named_Cap (System_Name)));
                  Named_Adds.Append
                    (F.New_Call_Statement
                       (F.New_Call
                          ("Given.Add",
                           [F.New_String_Literal (System_Name),
                            Cap_Argument])));
               end;

            elsif Placed.Role /= Null_Unbounded_String then
               Line ("cap",
                     Argument_Name & " " & Type_Name
                     & Natural'Image (Where.Index));
               Line ("member",
                     Idle.Commands.Launch_Name (Placed)
                     & Natural'Image (Where.Index));
               Use_Role;
               Use_Client;

            else
               Line ("argument", Argument_Name);
               Line ("type",
                     (if Argument.Field_Of /= Null_Unbounded_String
                      then "String"
                      elsif Placed.Kind = Interface_Argument
                      then "interface " & Type_Name
                      else Type_Name));
               if Typed then
                  Line ("carries", Carried_Text);
               end if;
               Line ("field", To_String (Argument.Field_Of));
               Line ("view", To_String (Argument.View_Of));
               if Argument.Mode = Out_Mode then
                  Line ("mode", "out");
               elsif Placed.Kind = Interface_Argument then
                  if Idle.Commands.Is_Transactional (Item, Argument) then
                     --  The shell gives it a version, which the command
                     --  commits (Rose ADR 0026).
                     Line ("transactional", "true");
                  end if;

                  --  The later interfaces of a list, each with its own
                  --  flags (Rose ADR 0012, section 6).

                  for Other of Argument.Accepts loop
                     Line ("accepts", Other);
                     if Idle.Commands.Is_Transactional (Item, Other) then
                        Line ("transactional", "true");
                     end if;
                  end loop;
               end if;
               if Where.Kind /= No_Place then
                  Line ("place",
                        (case Where.Kind is
                            when Word_Place => "word",
                            when Cap_Place  => "cap",
                            when Item_Place => "item",
                            when List_Place => "list",
                            when No_Place   => "")
                        & Natural'Image (Where.Index)
                        & (if Where.Kind = List_Place
                           then " word" & Natural'Image (Where.Count)
                           else ""));
               end if;
               if Placed.Selector.Kind = Word_Place then
                  Line ("selector",
                        "word" & Natural'Image (Placed.Selector.Index));
               end if;
               if Answer.Kind /= No_Place then
                  Line ("result",
                        (case Answer.Kind is
                            when Word_Place => "word",
                            when Cap_Place  => "cap",
                            when others     => "item")
                        & Natural'Image (Answer.Index));
               end if;
               if Argument.Has_Default then
                  --  Unlike other keys, an empty default is still a
                  --  default: without the line, petal would ask for the
                  --  argument.
                  Append (Lines, "default "
                          & Escape (To_String (Argument.Default.Text))
                          & Ada.Characters.Latin_1.LF);
               end if;
               if Idle.Commands.Has_Aspect (Argument.Aspects, "Short_Name")
               then
                  Line ("short",
                        Idle.Commands.Aspect (Argument.Aspects, "Short_Name"));
               end if;
               if Idle.Commands.Has_Aspect (Argument.Aspects, "Short_Value")
               then
                  Line ("short-value",
                        Idle.Commands.Aspect
                          (Argument.Aspects, "Short_Value"));
               end if;
               if Idle.Commands.Is_Passed_As_Interface (Argument) then
                  Line ("as-interface", "true");
               end if;
               if Placed.Interrupt.Kind = Cap_Place then
                  Line ("interrupt",
                        "cap" & Natural'Image (Placed.Interrupt.Index));
               end if;
               Line ("help",
                     Idle.Commands.Aspect
                       (Argument.Aspects, "Help",
                        Argument_Name & " (no help)"));

               if Placed.Kind = Interface_Argument
                 and then Answer.Kind = Cap_Place
               then
                  Return_Cap;
               elsif Placed.Kind = Interface_Argument
                 and then not Argument.Accepts.Is_Empty
               then
                  --  An in interface with a list: the command takes a
                  --  client of the one the shell chose.
                  Use_Client_List;
               elsif Typed then
                  Use_Typed_Stream;
               elsif Argument.Field_Of /= Null_Unbounded_String then
                  Use_Field;
               elsif Argument.View_Of /= Null_Unbounded_String then
                  Use_View;
               elsif Placed.Kind = Interface_Argument then
                  --  An in interface: the command takes a client, and
                  --  what it can do is the client's interface.
                  Use_Client;
               else
                  Add_Value (Placed);
               end if;
            end if;

            --  The Interrupt of the process that serves the interface, or
            --  the null cap if the caller sent none (Rose #1579).

            if Placed.Interrupt.Kind = Cap_Place and then not Host then
               Spec_Context.Add ("Rose.Capabilities");
               Arguments.Append
                 (F.New_Named
                    (Argument_Name & "_Interrupt",
                     F.New_Call
                       (Launch & "Cap_Argument",
                        [Call_Node, Literal (Placed.Interrupt.Index)])));
               Parameters.Append
                 (F.New_Parameter
                    (Argument_Name & "_Interrupt",
                     F.New_Name ("Rose.Capabilities.Capability")));
            end if;

            --  A category grants nothing: it is for Petal, which reads the
            --  signature before it launches (Rose ADR 0021).

            if Placed.Category /= Null_Unbounded_String
              and then not Categorised.Contains
                             (Idle.Names.Key (To_String (Placed.Role)))
            then
               Categorised.Append (Idle.Names.Key (To_String (Placed.Role)));
               Line ("category",
                     To_String (Placed.Role) & " "
                     & To_String (Placed.Category));

               --  An optional role is asked for only under a sudo that
               --  names its category, and is otherwise the null cap.

               if Placed.Optional then
                  Line ("optional", To_String (Placed.Role));
               end if;
            end if;

            --  A library role is bound to the library's directory for its
            --  package, by petal and every other launcher (Rose ADR 0062,
            --  section 3). Its one member is its only cap, and a library
            --  role has no category, so the line is written once. A
            --  package's library role adds the major that the command is
            --  built against, and the launcher binds the role to that
            --  major's directory (Rose ADR 0077, section 9).

            if Placed.Library /= Null_Unbounded_String then
               Line ("library",
                     To_String (Placed.Role) & " "
                     & To_String (Placed.Library)
                     & (if Placed.Major = Null_Unbounded_String then ""
                        else " " & To_String (Placed.Major)));
            end if;
         end;
      end loop;

      if System_Args.To_Array'Length > 0 then
         Main_Context.Add ("Rose.System_Calls");
         Statements.Append
           (F.New_Call_Statement
              (F.New_Call
                 ("Rose.System_Calls.Use_Capabilities",
                  System_Args.To_Array)));
      end if;

      --  A command that ignores a named signal tells the kernel before it
      --  starts, with the Handle_Signal cap just given (Rose #1663). If
      --  the launcher gave a null cap, the kernel isn't told, and the
      --  command runs as it would without the aspect.

      if Idle.Commands.Ignored_Signal (Item) /= "" then
         Main_Context.Add ("Rose.Signals");
         Main_Context.Add ("Rose.System_Calls");
         Statements.Append
           (F.New_If
              (Condition =>
                 F.New_Call
                   ("Rose.System_Calls.Ignore_Named_Signal",
                    [F.New_Name
                       ("Rose.Signals."
                        & Idle.Commands.Ignored_Signal (Item)
                        & "_Signal")]),
               Then_Part => [F.New_Null_Statement]));
      end if;

      --  A replaceable server (Rose ADR 0032) is given the version that it
      --  replaces, if there is one, as a cap after its other caps, and a
      --  state that it restores, if there is one, as the cap after that.
      --  Both are null for a fresh start. Neither is an argument of the
      --  procedure: the main reads the state first, with the Read_State
      --  procedure of the package that the aspect names, and the
      --  procedure starts from what was read. A restored state has no
      --  caps, so Read_State takes them from the command's caps, each
      --  named by its argument (section 10).
      --
      --  The main names its role members and interface arguments, and
      --  gives them to Rose.Replacement.Arguments before it uses any of
      --  them. A cap that the caller left null is then the old version's
      --  of the same name, so a caller can launch a new version with
      --  Previous alone (Rose #901). Stream roles aren't handed over.

      if Replaceable then
         declare
            State : constant String :=
              Idle.Commands.Aspect (Item.Aspects, "Replaceable");
            Index : Natural := 0;
         begin
            for Placed of Signature loop
               if Placed.Where.Kind = Cap_Place then
                  Index := Natural'Max (Index, Placed.Where.Index + 1);
               end if;
               if Placed.Interrupt.Kind = Cap_Place then
                  Index := Natural'Max (Index, Placed.Interrupt.Index + 1);
               end if;
            end loop;

            Line ("argument", "Previous");
            Line ("type", "interface Replaceable");
            Line ("place", "cap" & Natural'Image (Index));
            Line ("help",
                  "the version of the server that this one replaces,"
                  & " or none");
            Line ("previous", "cap" & Natural'Image (Index));

            Line ("argument", "Saved");
            Line ("type", "interface Reader");
            Line ("place", "cap" & Natural'Image (Index + 1));
            Line ("help",
                  "a saved state of the server to start from, or none");
            Line ("saved", "cap" & Natural'Image (Index + 1));

            Declares.Append
              (F.New_Call_Statement
                 (F.New_Call
                    (Launch & "Declare_Cap",
                     [Call_Node, F.New_String_Literal ("Previous"),
                      Literal (Index)])));
            Declares.Append
              (F.New_Call_Statement
                 (F.New_Call
                    (Launch & "Declare_Cap",
                     [Call_Node, F.New_String_Literal ("Saved"),
                      Literal (Index + 1)])));

            Main_Context.Add ("Rose.Replacement");
            Main_Context.Add (State);
            Declarations.Append
              (F.New_Object
                 ("Given",
                  F.New_Name ("Rose.Replacement.Named_Caps")));
            Declarations.Append
              (F.New_Object
                 ("Restore_Caps",
                  F.New_Name ("Rose.Replacement.Named_Caps")));
            for Named of Named_Adds.To_Array loop
               Prelude.Append (Named);
            end loop;
            Prelude.Append
              (F.New_Assignment
                 (F.New_Name ("Restore_Caps"),
                  F.New_Call
                    ("Rose.Replacement.Arguments",
                     [F.New_Call
                        (Launch & "Cap_Argument",
                         [Call_Node, Literal (Index)]),
                      F.New_Name ("Given")])));
            Statements.Append
              (F.New_Call_Statement
                 (F.New_Call
                    ("Rose.Replacement.Start",
                     [F.New_Call
                        (Launch & "Cap_Argument",
                         [Call_Node, Literal (Index)]),
                      F.New_Call
                        (Launch & "Cap_Argument",
                         [Call_Node, Literal (Index + 1)]),
                      F.New_Name ("Restore_Caps"),
                      F.New_Attribute
                        (F.New_Name (State & ".Read_State"), "Access")])));
         end;
      end if;

      --  The instances of Rose.Typed_Streams for the streams that carry
      --  records, which the procedure's parameters name (Rose #1216).

      if Instances.To_Array'Length > 0 then
         Syn.Units.Write
           (F.New_Compilation_Unit
              (Context => Streams_Context.To_Array (F),
               Item    => F.New_Package (Streams_Name, Instances.To_Array)),
            Output_Directory);
      end if;

      --  The procedure spec.

      Syn.Units.Write
        (F.New_Compilation_Unit
           (Context => Spec_Context.To_Array (F),
            Item    => F.New_Procedure (Name, Parameters.To_Array)),
         Output_Directory);

      --  The metadata.

      declare
         Text : constant not null Syn.Node_Access :=
           String_Value (F, To_String (Lines));
      begin
         Syn.Units.Write
           (F.New_Compilation_Unit
              (Item =>
                 F.New_Package
                   (Metadata_Name,
                    [F.New_Object
                       ("Text", F.New_Name ("String"), Text,
                        Is_Constant => True,
                        Aspects     =>
                          (if Host then Syn.No_Nodes
                           else
                             [F.New_Aspect
                                ("Linker_Section",
                                 F.New_String_Literal
                                   (".rose_command"))]))])),
            Output_Directory);
      end;

      --  The main: receive the launch invocation, give the standard
      --  streams and system caps to the run-time system, open the
      --  interface arguments, call the command, and complete with its
      --  results. A server then calls the procedure that its Server
      --  aspect names, which serves and does not return. The main withs
      --  the metadata only to link it into the executable.
      --
      --  For the user target, a command that handles Interrupt gets
      --  Rose.Interfaces.Objects.Interrupted from a call that an
      --  Interrupt cancels (rose#1076). If it doesn't catch it, the main
      --  fails the launch call with "interrupted", and returns: a server
      --  doesn't serve. The handler covers only the statements before
      --  the reply, so that a server's exception can't reply twice.

      Main_Context.Add
        (Launch (Launch'First .. Launch'Last - 1));
      Main_Context.Add (Name);
      Main_Context.Add (Metadata_Name);

      if Host then
         Write_Host_Main;
         return;
      end if;

      if Target = User_Target then
         Main_Context.Add ("Rose.Interfaces.Objects");
      end if;

      --  The names that Receive binds the launch call's manifest to (Rose
      --  ADR 0052), each with the place where the main reads it, and its
      --  default if it has one. A role's cap is null if it isn't sent,
      --  and an argument without a default is required, but for those of
      --  a replaceable server: a new version can be launched with
      --  Previous alone, and takes what it isn't sent from the version it
      --  replaces (Rose #901), so each has a default: the null cap, "",
      --  zero, or False. The declarations of Previous and Saved are
      --  already there, for a replaceable server.

      for Placed of Signature loop
         declare
            use type Idle.Syntax.Parameter_Mode;
            Argument  : Idle.Syntax.Argument renames Placed.Argument;
            Where     : Idle.Commands.Place renames Placed.Where;
            Defaulted : constant Boolean :=
              Argument.Mode = Idle.Syntax.In_Mode
              and then Argument.Has_Default;
            Default   : constant String :=
              (if Defaulted then To_String (Argument.Default.Text)
               else (case Placed.Kind is
                        when Boolean_Argument  => "False",
                        when Positive_Argument => "1",
                        when others            => "0"));
            Optional  : constant Boolean := Defaulted or else Replaceable;
            --  An argument with a default, or one of a replaceable
            --  server, which takes Default if it has none.

            procedure Add
              (Procedure_Name : String;
               Arguments      : Syn.Node_Array);

            ---------
            -- Add --
            ---------

            procedure Add
              (Procedure_Name : String;
               Arguments      : Syn.Node_Array)
            is
            begin
               Declares.Append
                 (F.New_Call_Statement
                    (F.New_Call
                       (Launch & Procedure_Name,
                        [Call_Node,
                         F.New_String_Literal
                           (Idle.Commands.Launch_Name (Placed))]
                        & Arguments)));
            end Add;

         begin
            case Where.Kind is
               when No_Place =>
                  null;
               when Cap_Place =>
                  Add ("Declare_Cap",
                       [Literal (Where.Index)]
                       & (if Placed.Role = Null_Unbounded_String
                            and then not Optional
                          then [F.New_Name ("True")]
                          else Syn.No_Nodes));
               when Word_Place =>
                  Add ((if Placed.Kind = Boolean_Argument
                        then "Declare_Boolean" else "Declare_Natural"),
                       [Literal (Where.Index)]
                       & (if Optional then [F.New_Name (Default)]
                          else Syn.No_Nodes));
               when Item_Place =>
                  Add ("Declare_String",
                       [Literal (Where.Index)]
                       & (if Defaulted then [F.New_String_Literal (Default)]
                          elsif Replaceable then [F.New_String_Literal ("")]
                          else Syn.No_Nodes));
               when List_Place =>
                  Add ("Declare_List",
                       [Literal (Where.Index), Literal (Where.Count)]);
            end case;

            if Placed.Selector.Kind = Word_Place then
               Declares.Append
                 (F.New_Call_Statement
                    (F.New_Call
                       (Launch & "Declare_Natural",
                        [Call_Node,
                         F.New_String_Literal
                           (Idle.Commands.Selector_Name (Placed)),
                         Literal (Placed.Selector.Index),
                         Literal (0)])));
            end if;

            if Placed.Interrupt.Kind = Cap_Place then
               Declares.Append
                 (F.New_Call_Statement
                    (F.New_Call
                       (Launch & "Declare_Cap",
                        [Call_Node,
                         F.New_String_Literal
                           (Idle.Commands.Interrupt_Name (Placed)),
                         Literal (Placed.Interrupt.Index)])));
            end if;
         end;
      end loop;

      --  Ada.Command_Line reports the command's full name and its list
      --  argument, if it has one, which is the only one it can have.

      Line_Arguments.Append (String_Value (F, Name));
      for Placed of Signature loop
         if Placed.Kind = String_List_Argument
           and then Idle.Syntax."="
             (Placed.Argument.Mode, Idle.Syntax.In_Mode)
         then
            Line_Arguments.Append
              (F.New_Call
                 (Launch & "String_List_Argument",
                  [Call_Node, Literal (Placed.Where.Index),
                   Literal (Placed.Where.Count)]));
         end if;
      end loop;

      if Idle.Commands.Has_Aspect (Item.Aspects, "Server") then
         declare
            Server : constant String :=
              Idle.Commands.Aspect (Item.Aspects, "Server");
            Dot    : Natural := 0;
         begin
            for I in Server'Range loop
               if Server (I) = '.' then
                  Dot := I;
               end if;
            end loop;
            Main_Context.Add
              (if Dot = 0 then Server
               else Server (Server'First .. Dot - 1));
            Serve.Append (F.New_Call_Statement (F.New_Name (Server)));
         end;
      end if;

      declare
         Body_Statements : constant Syn.Node_Array :=
           Declares.To_Array
           & [F.New_Call_Statement
                (F.New_Call (Launch & "Receive", [Call_Node]))]
           & Prelude.To_Array
           & Statements.To_Array
           & Starts.To_Array
           & Bindings.To_Array
           & [F.New_Call_Statement
                (F.New_Call
                   (Launch & "Set_Command_Line",
                    Line_Arguments.To_Array))]
           & [F.New_Call_Statement
                (if Arguments.To_Array'Length = 0
                 then F.New_Name (Name)
                 else F.New_Call (Name, Arguments.To_Array))]
           & Flushes.To_Array
           & Results.To_Array
           & [F.New_Call_Statement
                (F.New_Call (Launch & "Complete", [Call_Node]))];
         --  From the launch call to its reply.

         Interrupted : constant Syn.Node_Array :=
           [F.New_Handler
              (Statements =>
                 [F.New_Call_Statement
                    (F.New_Call
                       (Launch & "Fail",
                        [Call_Node,
                         F.New_String_Literal ("interrupted")]))]
                 & (if Serve.To_Array'Length = 0 then Syn.No_Nodes
                    else [F.New_Return]),
               Exceptions =>
                 [F.New_Name ("Rose.Interfaces.Objects.Interrupted")])];
         --  For the user target, whose clients raise Interrupted.
      begin
         Syn.Units.Write
           (F.New_Compilation_Unit
              (Context =>
                 Main_Context.To_Array (F)
                 & [F.New_Raw
                      ("pragma Unreferenced (" & Metadata_Name & ");")],
               Item    =>
                 F.New_Subprogram_Body
                   (Specification => F.New_Procedure (Main_Name),
                    Declarations  =>
                      [F.New_Object
                         ("Call",
                          F.New_Name (Launch & "Launch_Call"))]
                      & Declarations.To_Array,
                    Statements    =>
                      (if Target = User_Target
                       then [F.New_Block
                               (Statements => Body_Statements,
                                Handlers   => Interrupted)]
                       else Body_Statements)
                      & Serve.To_Array)),
            Output_Directory);
      end;

      if Target = User_Target then
         Generate_Client (Item, Output_Directory);
      end if;
   end Generate_Command;

   ----------------------
   -- Generate_Package --
   ----------------------

   procedure Generate_Package
     (Item             : Idle.Syntax.Interface_Declaration;
      Output_Directory : String)
   is
      F       : Syn.Factory.Factory;
      Name    : constant String := To_String (Item.Name);
      Details : Node_List;

      procedure Add (Constant_Name, Aspect_Name, Default : String);

      ---------
      -- Add --
      ---------

      procedure Add (Constant_Name, Aspect_Name, Default : String) is
         Value : constant String :=
           Idle.Commands.Detail (Item, Aspect_Name);
         Text  : constant not null Syn.Node_Access :=
           String_Value (F, (if Value = "" then Default else Value));
      begin
         Details.Append
           (F.New_Object
              (Constant_Name, F.New_Name ("String"), Text,
               Is_Constant => True));
      end Add;

   begin
      Add ("Title", "Title", Name);
      Add ("Version", "Version", "0.0.0");
      Add ("Copyright", "Copyright", "");
      Add ("Authors", "Authors", "");
      Add ("Summary", "Summary", Name & " (no summary)");
      Add ("License", "License", "");
      Add ("Help_Footer", "Help_Footer", "");

      Syn.Units.Write
        (F.New_Compilation_Unit
           (Item => F.New_Package (Name, Details.To_Array)),
         Output_Directory);
   end Generate_Package;

   ------------------
   -- String_Value --
   ------------------

   function String_Value
     (F    : in out Syn.Factory.Factory;
      Text : String)
      return not null Syn.Node_Access
   is
      Parts : Node_List;
      First : Positive := Text'First;
   begin
      while First <= Text'Last loop
         declare
            Break : constant Natural :=
              Ada.Strings.Fixed.Index
                (Text (First .. Text'Last), [1 => Ada.Characters.Latin_1.LF]);
            Last  : constant Natural :=
              (if Break = 0 then Text'Last else Break - 1);
            Start : Positive := First;
         begin
            while Start <= Last loop
               declare
                  Stop : Natural :=
                    Natural'Min (Last, Start + Chunk_Length - 1);
               begin
                  if Stop < Last then
                     for Space in reverse Start + Chunk_Length / 2 .. Stop
                     loop
                        if Text (Space) = ' ' then
                           Stop := Space;
                           exit;
                        end if;
                     end loop;
                  end if;
                  Parts.Append (F.New_String_Literal (Text (Start .. Stop)));
                  Start := Stop + 1;
               end;
            end loop;
            if Break /= 0 then
               Parts.Append (F.New_Name ("ASCII.LF"));
               First := Break + 1;
            else
               First := Text'Last + 1;
            end if;
         end;
      end loop;

      if Parts.To_Array'Length = 0 then
         return F.New_String_Literal ("");
      else
         return F.New_Concatenation (Parts.To_Array);
      end if;
   end String_Value;

end Idle.Targets.Kernel.Commands;
