with Ada.Containers.Vectors;
with Ada.Strings.Unbounded;

with Idle.Syntax;

package Idle.Commands is

   --  Commands, packages and roles (blancolioni/idle#2): their checks,
   --  and what the generators need to know about them.

   use Ada.Strings.Unbounded;

   function Check (Item : Idle.Syntax.Interface_Declaration) return Boolean;
   --  Report what is wrong with the command, package or role Item through
   --  Idle.Diagnostics. True if there was nothing to report.

   type Argument_Type is
     (Boolean_Argument, Natural_Argument, Positive_Argument,
      String_Argument, String_List_Argument, Interface_Argument,
      Other_Argument);

   function Type_Of
     (Near : Idle.Syntax.Interface_Declaration;
      Item : Idle.Syntax.Argument)
      return Argument_Type;
   --  The kind of the argument or role member Item, declared by Near. A
   --  type that is not predefined is an Interface_Argument if it names an
   --  interface, and an Other_Argument if it does not.

   type Place_Kind is
     (No_Place, Word_Place, Cap_Place, Item_Place, List_Place);

   type Place is record
      Kind  : Place_Kind := Word_Place;
      Index : Natural := 0;
      --  The data word or cap of a Word_Place or Cap_Place, or the first
      --  buffer item of an Item_Place or List_Place.
      Count : Natural := 0;
      --  For a List_Place, the data word that holds its number of items.
   end record;
   --  Where an argument is in the launch invocation: role members are
   --  caps, first and in role order, and then interface arguments, in
   --  declaration order; scalars and a list's count are data words, in
   --  declaration order; and strings are buffer items, those of string
   --  arguments first, in declaration order, then a list's. An out
   --  argument has no place in the invocation (No_Place).
   --
   --  Where a result is in the reply to the launch invocation: out
   --  scalars are data words from 1, after the completion word, out
   --  strings are buffer items from 1, and out interfaces are caps from 0
   --  (Cap_Place), each in declaration order.
   --
   --  An argument is in or out (Rose ADR 0012, section 1): the mode is
   --  only the direction. What a command can do with an interface is its
   --  type, and whether the shell gives it a version is its type too
   --  (Is_Transactional, Rose ADR 0026).

   function Is_Transactional
     (Near : Idle.Syntax.Interface_Declaration;
      Item : Idle.Syntax.Argument)
      return Boolean;

   function Is_Transactional
     (Near      : Idle.Syntax.Interface_Declaration;
      Type_Name : String)
      return Boolean;
   --  The same, for the interface Type_Name, named beside Near.
   --  True if Item, an argument declared by Near, is an interface that is
   --  Transactional or inherits from it: the shell gives the command a
   --  version, which the command commits itself (Rose ADR 0026).

   function Defaults_To_Standard_Output
     (Item : Idle.Syntax.Argument)
      return Boolean;
   --  True if the default of the argument Item is the name
   --  Standard_Output (idle#142): an in argument of the type of the
   --  Standard_Output role's member, such as Output : in Writer :=
   --  Standard_Output. As for Standard_Input, the shell passes the job's
   --  standard output if it is not given, and opens the file named if it
   --  is, and the command is passed the cap of the stream's subprogram,
   --  unless the argument is passed as an interface.

   function Is_Passed_As_Interface
     (Item : Idle.Syntax.Argument)
      return Boolean;
   --  True if the argument Item has the aspect As_Interface, which only
   --  an argument that defaults to Standard_Output can have (Rose #1632).
   --  The shell passes the interface cap of the Stream_Writer where the
   --  job's output goes, or of the file it names, and not the cap of the
   --  stream's subprogram, so that the command can give the writer to
   --  another process, as an interpreter's output. The metadata says
   --  "as-interface true".

   function Passes_Interrupt
     (Item : Idle.Syntax.Argument)
      return Boolean;
   --  True if the argument Item has the aspect With_Interrupt, which only
   --  an in interface argument can have (Rose #1579). The caller can send
   --  the signal cap for the Interrupt of the process that serves the
   --  interface, as an optional cap after the argument's own, and the
   --  command is passed it, or the null cap, as a Capability named after
   --  the argument, with "_Interrupt". A front end gives it to the
   --  console while the interface runs a line, so that Ctrl-C reaches the
   --  process that runs it. The metadata says "interrupt cap N".

   function Defaults_To_Standard_Input
     (Item : Idle.Syntax.Argument)
      return Boolean;
   --  True if the default of the argument Item is the name Standard_Input
   --  (idle#52): an in argument of the type of the Standard_Input role's
   --  member, such as File : in Reader := Standard_Input. If it is not
   --  given, the shell passes the job's standard input; if it is, a
   --  stream that the shell opens. Either way the command is passed the
   --  cap of the stream's one subprogram, as for the role, and not an
   --  interface cap.

   function Defaults_To_Null
     (Item : Idle.Syntax.Argument)
      return Boolean;
   --  True if the default of the argument Item is null (idle#191): an in
   --  interface argument that may be left out, such as Archive : in File
   --  := null. The metadata says "default null"; the shell gives the null
   --  cap if it isn't given, and the command's object of the interface
   --  then has a null cap, which the command tests with the object's
   --  <Interface>_Cap function before it calls it. A stream argument,
   --  which the shell opens, can't default to null.

   function Defaults_To_Standard_Stream
     (Item : Idle.Syntax.Argument)
      return Boolean
   is (Defaults_To_Standard_Input (Item)
       or else Defaults_To_Standard_Output (Item));

   function Is_Input_Stream
     (Near     : Idle.Syntax.Interface_Declaration;
      Argument : Idle.Syntax.Argument)
      return Boolean;
   --  True if Argument, declared by Near, is an in argument of the type
   --  of the Standard_Input role's member, whether or not it defaults to
   --  Standard_Input (Rose #1385). The role is the Standard_Input beside
   --  the type: Streams.Standard_Input for Streams.Reader. The shell opens
   --  a reader on the file the argument names, and passes the cap of the
   --  stream's one subprogram, as it does for a default of Standard_Input.

   function Is_Stream_Argument
     (Near     : Idle.Syntax.Interface_Declaration;
      Argument : Idle.Syntax.Argument)
      return Boolean
   is (Is_Input_Stream (Near, Argument)
       or else (Defaults_To_Standard_Output (Argument)
                and then not Is_Passed_As_Interface (Argument)));
   --  True if Argument is passed the cap of a stream's subprogram, and
   --  not an interface cap.

   function Is_Transient
     (Item : Idle.Syntax.Interface_Declaration)
      return Boolean;
   --  True if the command Item has the Transient aspect: its processes are
   --  never saved in a checkpoint, so nothing they hold reaches the disk
   --  (rose#524, idle#127). The metadata says "transient true", and Rose's
   --  exec launches the program as transient.

   type Stream is (No_Stream, Input_Stream, Output_Stream, Error_Stream);

   type System_Cap is
     (No_System_Cap, Create_Endpoint_Cap, Delete_Cap, Rescind_Cap,
      Handle_Signal_Cap);
   --  A role member that the generated main passes to
   --  Rose.System_Calls.Use_Capabilities, by its name. Handle_Signal is
   --  the kernel cap with which a process says which named signals it
   --  handles or ignores (Rose #1075, #1663).

   function Ignored_Signal
     (Item : Idle.Syntax.Interface_Declaration)
      return String;
   --  The named signal that the command Item ignores, from its Ignores
   --  aspect, as "Interrupt", or "" if it has none (Rose #1663). The
   --  generated main tells the kernel before it calls the command.

   type Placed_Argument is record
      Argument  : Idle.Syntax.Argument;
      Role      : Unbounded_String;
      --  The role it comes from, or "" for a declared argument.
      Category  : Unbounded_String;
      --  The category of that role, or "" if it is public or the
      --  argument is declared (Rose ADR 0021).
      Library   : Unbounded_String;
      --  The package whose directory in the library that role gives, as
      --  Language.Raven, or "" if it is not a library role (Rose ADR
      --  0062).
      Major     : Unbounded_String;
      --  The major of that package that the command is built against, as
      --  1 or 0.4, or "" for a library of Rose's base system, which has
      --  no major (Rose ADR 0077, section 9).
      Optional  : Boolean := False;
      --  The command names that role "optional Role": the shell asks for
      --  it only under a sudo that names its category, and otherwise
      --  gives the null cap (Rose ADR 0021).
      Stream    : Commands.Stream := No_Stream;
      Record_Name : Unbounded_String;
      --  For a stream, the record it carries, named by its interface, as
      --  Core.Files.File_Info, or "" for text (Rose #1216).
      System    : System_Cap := No_System_Cap;
      Kind      : Argument_Type := Other_Argument;
      Where     : Place;
      Result    : Place := (Kind => No_Place, others => <>);
      Selector  : Place := (Kind => No_Place, others => <>);
      --  For an argument whose type is a list of interfaces, the data
      --  word that says which of them its cap is for: 0 for the first, N
      --  for the Nth after it (Rose ADR 0012, section 6). It is the
      --  argument's own data word, in declaration order with the others.
      Interrupt : Place := (Kind => No_Place, others => <>);
      --  For an argument that Passes_Interrupt, the cap after its own: the
      --  signal cap for the Interrupt of the process that serves it, or
      --  the null cap (Rose #1579).
   end record;

   package Placed_Vectors is
     new Ada.Containers.Vectors (Positive, Placed_Argument);

   function Launch_Name (Placed : Placed_Argument) return String;
   --  The name of Placed in the manifest of a launch call (Rose ADR 0052):
   --  for a role member, the full name of its role, such as
   --  Streams.Standard_Output, since each role member is named after its
   --  role (or the role and the member, if it isn't); for an argument,
   --  its own name.

   function Selector_Name (Placed : Placed_Argument) return String
   is (Launch_Name (Placed) & "'Selector");
   --  The name of the selector word of Placed in that manifest.

   function Interrupt_Name (Placed : Placed_Argument) return String
   is (Launch_Name (Placed) & "'Interrupt");
   --  The name of the Interrupt cap of Placed in that manifest.

   function Signature
     (Item : Idle.Syntax.Interface_Declaration)
      return Placed_Vectors.Vector;

   function Stream_Record
     (Item : Idle.Syntax.Interface_Declaration;
      Role : String)
      return String;
   --  The record that the command Item names after its role Role, as
   --  written, or "" if it names none (Rose #1216).

   function Find_Record
     (Item      : Idle.Syntax.Interface_Declaration;
      Name      : String;
      Declaring : out Idle.Syntax.Interface_Declaration;
      Found     : out Idle.Syntax.Type_Declaration)
      return Boolean;
   --  The record Name, named by the command Item, and the interface that
   --  declares it. False if there is no such type, or it isn't a record.

   function Is_Typed
     (Item : Idle.Syntax.Interface_Declaration)
      return Boolean
   is ((for some Name of Item.Parent_Records => Name /= "")
       or else Item.Type_Parameter /= Null_Unbounded_String
       or else (for some Argument of Item.Arguments =>
                  Argument.Carries /= Null_Unbounded_String
                  or else Argument.Field_Of /= Null_Unbounded_String));
   --  True if the command Item names a record for one of its roles or
   --  arguments, or has a type parameter (idle#142). A stream of
   --  Code_Point is typed too (idle#177).

   function Is_Code_Point (Name : String) return Boolean;
   --  True if Name, which names what a stream carries, is the built-in
   --  element Code_Point: a Unicode scalar value, packed as UTF-8, with
   --  no list header (Rose ADR 0013, section 3; ADR 0048, section 5;
   --  idle#177). It is a stream element only, so anywhere else it is not
   --  a type.

   Code_Point_Only : constant String :=
     "Code_Point is a stream element only, as in Standard_Output"
     & " (Code_Point) or Stream_Reader (Code_Point)";
   --  The error for Code_Point used as any other type.

   function Carries_Code_Point
     (Item : Idle.Syntax.Interface_Declaration)
      return Boolean;
   --  True if a role or an argument of the command Item is a stream of
   --  Code_Point.

   function View_Argument_Name
     (Item : Idle.Syntax.Interface_Declaration)
      return String
   is (To_String (Item.Type_Parameter) & "_View");
   --  The argument that the shell passes a bound's view in (idle#142).

   function Standard_Input_Of
     (Item : Idle.Syntax.Interface_Declaration)
      return String;
   --  The argument of the command Item that defaults to Standard_Input
   --  and carries its type parameter, or "" if there is none. Its list's
   --  header tells the command what its type parameter is (idle#142).
   --  The arguments of the command Item, the members of its roles first,
   --  each with its place in the launch invocation.

   function Aspect
     (Aspects : Idle.Syntax.Aspect_Vectors.Vector;
      Name    : String;
      Default : String := "")
      return String;
   --  The text of the aspect Name in Aspects, or Default if there is none.

   function Has_Aspect
     (Aspects : Idle.Syntax.Aspect_Vectors.Vector;
      Name    : String)
      return Boolean;

   function Package_Name
     (Item : Idle.Syntax.Interface_Declaration)
      return String;
   --  The package of the command Item: its name without the last part.

   function Simple_Name (Name : String) return String;
   --  The last part of the qualified name Name.

   function Detail
     (Item : Idle.Syntax.Interface_Declaration;
      Name : String)
      return String;
   --  The aspect Name of the package Item, or, if Item leaves it out and
   --  the aspect is one that is inherited, that of the nearest enclosing
   --  package that gives it, or "".

end Idle.Commands;
