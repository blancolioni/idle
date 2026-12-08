with Ada.Containers.Indefinite_Vectors;
with Ada.Containers.Vectors;
with Ada.Strings.Unbounded;

package Idle.Syntax is

   --  The abstract syntax tree of an IDL file. Names are kept as they are
   --  written; Idle.Names turns them into Ada names.

   use Ada.Strings.Unbounded;

   package String_Vectors is
     new Ada.Containers.Indefinite_Vectors (Positive, String);

   type Source_Position is record
      Line   : Natural := 0;
      Column : Natural := 0;
   end record;

   type Parameter_Mode is (In_Mode, Out_Mode, In_Out_Mode);

   type Type_Reference is record
      Name         : Unbounded_String;
      Is_Interface : Boolean := False;
   end record;
   --  A type named in a declaration. Is_Interface is True for
   --  "interface X", a value of the interface X.

   type Parameter is record
      Name     : Unbounded_String;
      Mode     : Parameter_Mode := In_Mode;
      Of_Type  : Type_Reference;
      Position : Source_Position;
   end record;

   package Parameter_Vectors is
     new Ada.Containers.Vectors (Positive, Parameter);

   type Subprogram is record
      Name        : Unbounded_String;
      Is_Function : Boolean := False;
      Parameters  : Parameter_Vectors.Vector;
      Result      : Type_Reference;
      --  The result type of a function.
      Pinned_Id   : Long_Long_Long_Integer := 0;
      --  The id given by an Endpoint_Id aspect, or zero if it has none.
      Position    : Source_Position;
   end record;

   package Subprogram_Vectors is
     new Ada.Containers.Vectors (Positive, Subprogram);

   type Constant_Declaration is record
      Name     : Unbounded_String;
      Value    : Unbounded_String;
      --  An integer literal or a name, as written.
      Position : Source_Position;
   end record;

   package Constant_Vectors is
     new Ada.Containers.Vectors (Positive, Constant_Declaration);

   type Value_Kind is
     (Integer_Value, Character_Value, String_Value, Name_Value);

   type Aspect_Value is record
      Kind     : Value_Kind := Name_Value;
      Text     : Unbounded_String;
      Position : Source_Position;
   end record;
   --  An aspect's value, or an argument's default. Text is the value as
   --  written, except for a string, which is its contents: without its
   --  quotes, with doubled quotes undoubled, concatenations joined, a text
   --  block's common indentation removed, and a Text_File's contents read.
   --  A character is the character itself.

   type Aspect is record
      Name      : Unbounded_String;
      Value     : Aspect_Value;
      Has_Value : Boolean := True;
      --  False for an aspect given without a value, whose Value is the
      --  name True.
      Position  : Source_Position;
   end record;

   package Aspect_Vectors is
     new Ada.Containers.Vectors (Positive, Aspect);

   type Type_Kind is (Range_Type, Derived_Type, Enumeration_Type, Record_Type);

   type Field is record
      Name        : Unbounded_String;
      Of_Type     : Type_Reference;
      Has_Default : Boolean := False;
      Default     : Aspect_Value;
      --  The default, as in Size : Bytes := 0, which a decoded record
      --  takes when the sender's record has fewer fields (idle#114).
      Position    : Source_Position;
   end record;
   --  A field of a record type (idle#113).

   package Field_Vectors is
     new Ada.Containers.Vectors (Positive, Field);

   type Type_Declaration is record
      Name     : Unbounded_String;
      Kind     : Type_Kind := Range_Type;
      Low      : Unbounded_String;
      High     : Unbounded_String;
      --  The bounds of a range type, as written: integer literals or
      --  names of constants.
      Parent   : Type_Reference;
      --  The parent of a derived type.
      Literals : String_Vectors.Vector;
      --  The literals of an enumeration type.
      Fields   : Field_Vectors.Vector;
      --  The fields of a record type, in the order they are declared,
      --  which is the order they are encoded in.
      Aspects  : Aspect_Vectors.Vector;
      --  The aspects after the type's definition, as in
      --  type Bytes is new Word_64 with Unit => "B" (idle#118). A record
      --  takes none.
      Position : Source_Position;
   end record;
   --  A type declared by an interface. A record type is written
   --
   --    type File_Info is record
   --       Name : String;
   --       Size : Natural;
   --    end record;

   package Type_Vectors is
     new Ada.Containers.Vectors (Positive, Type_Declaration);

   type Unit_Kind is (Interface_Unit, Command_Unit, Package_Unit, Role_Unit);
   --  What an IDL file declares.

   type Argument is record
      Name        : Unbounded_String;
      Mode        : Parameter_Mode := In_Mode;
      Of_Type     : Type_Reference;
      Accepts     : String_Vectors.Vector;
      --  The interfaces after the first, for a type that is a list joined
      --  by "or", as written: Files.Transactional_Writable_File in
      --  "in Files.File or Files.Transactional_Writable_File" (Rose ADR
      --  0012, section 6). Empty for a single type.
      Has_Default : Boolean := False;
      Default     : Aspect_Value;
      Aspects     : Aspect_Vectors.Vector;
      Carries     : Unbounded_String;
      --  For a stream, what it carries, as in Streams.Reader (T): the
      --  command's type parameter or a record, or "" for text (idle#142).
      Field_Of    : Unbounded_String;
      --  For "field of T", the type parameter T (idle#142).
      View_Of     : Unbounded_String;
      --  For the argument that the shell passes a bound's view in, which
      --  Idle.Commands.Signature adds, the type parameter (idle#142).
      Position    : Source_Position;
   end record;
   --  An argument of a command, or a member of a role, which has no mode,
   --  default or aspects, and whose type is always an interface.

   package Argument_Vectors is
     new Ada.Containers.Vectors (Positive, Argument);

   type View_Field is record
      Target   : Unbounded_String;
      Value    : Aspect_Value;
      --  A field of the source, or a path into its records, such as
      --  Where.Path, which is a name; or a constant.
      Position : Source_Position;
   end record;
   --  Target => Value, in a view.

   package View_Field_Vectors is
     new Ada.Containers.Vectors (Positive, View_Field);

   type View_Declaration is record
      Name       : Unbounded_String;
      --  The name of a named view, or "" for the default view of its
      --  source as its target.
      Source     : Type_Reference;
      Target     : Type_Reference;
      Fields     : View_Field_Vectors.Vector;
      Others_Box : Boolean := False;
      --  True for "others => <>": each target field not given takes the
      --  source's field of the same name and type, or its default.
      Position   : Source_Position;
   end record;
   --  How a record becomes another (idle#117, Rose ADR 0048):
   --
   --    view Grep.Grep_Match as Location is
   --       Path   => File,
   --       others => <>;
   --    end view;
   --
   --    view Created of Files.File_Info as Dated is
   --       At => Created;
   --    end view;

   package View_Vectors is
     new Ada.Containers.Vectors (Positive, View_Declaration);

   type Interface_Declaration is record
      Kind        : Unit_Kind := Interface_Unit;
      Name        : Unbounded_String;
      File_Name   : Unbounded_String;
      Parents     : String_Vectors.Vector;
      Parent_Records : String_Vectors.Vector;
      Type_Parameter : Unbounded_String;
      Bound          : Unbounded_String;
      --  A command's type parameter and its bound, as written, as in
      --  "command Rose.Core.Since (T as Core.Units.Dated)", or "" if it
      --  has none or no bound (idle#142).
      --  For each of Parents, the record named after it, as in
      --  Streams.Standard_Output (Core.Files.File_Info), or "" if there
      --  is none. Only a command's stream roles take one (Rose #1216).
      Optional_Parents : String_Vectors.Vector;
      --  The command's roles that are written "optional Role", by
      --  Idle.Names.Key: categorised roles that the shell asks for only
      --  under a sudo that names their category, and gives as the null
      --  cap otherwise (Rose ADR 0021).
      Constants   : Constant_Vectors.Vector;
      Types       : Type_Vectors.Vector;
      Subprograms : Subprogram_Vectors.Vector;
      Views       : View_Vectors.Vector;
      Aspects     : Aspect_Vectors.Vector;
      Arguments   : Argument_Vectors.Vector;
      Pinned_Id   : Long_Long_Long_Integer := 0;
      --  The id given by an Endpoint_Id aspect, or zero if it has none.
      Position    : Source_Position;
   end record;
   --  The unit an IDL file declares, which despite the name can be any
   --  Kind of unit:
   --
   --    an interface   Parents, Constants, Types, Subprograms and Views
   --    a command      Parents are its roles, Aspects and Arguments
   --    a package      Aspects
   --    a role         Parents are its parent roles, Arguments its members
   --                   and Aspects its Category, if it has one
   --
   --  Name is qualified for a command or a package, such as
   --  Rose.Core.Echo. Each list is in the order it is declared.

end Idle.Syntax;
