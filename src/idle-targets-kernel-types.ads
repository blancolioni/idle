with Ada.Strings.Unbounded;

with Syn;
with Syn.Factory;

with Idle.Names;
with Idle.Syntax;

private package Idle.Targets.Kernel.Types is

   --  How the kernel target passes each IDL type: its Ada type, the unit
   --  that declares it, and how it is encoded in an invocation record.
   --  The encoding is the one the original IDL compiler used, which the
   --  kernel also uses where it builds or decodes an invocation itself.

   use Ada.Strings.Unbounded;

   type Category is
     (Word_Value,
      --  One data word.
      Double_Word_Value,
      --  A 64-bit value: two data words on i686, low word first, with no
      --  alignment, and one on x86_64 (Word_Position).
      Capability_Value,
      --  One cap slot.
      String_Value,
      --  The invocation buffer.
      Storage_Value,
      --  The invocation buffer.
      Record_Value,
      --  The invocation buffer, holding the record's encoding (idle#113).
      --  User and host targets only.
      Interface_Value,
      --  One cap slot, holding the interface cap.
      Unknown);

   type Encoding is
     (Native,
      --  Word, Word_32, Word_64, Natural, Positive: sent as they are.
      Converted,
      --  Range and derived types: converted to Word or Word_64.
      Enumeration,
      --  Sent as its position.
      Boolean_Word,
      --  Sent as 0 or 1; any non-zero word is True.
      Signed,
      --  Integer_32 and Integer_64: two's complement, in one word or two.
      --  Send_Integer_32, Send_Integer_64, Get_Integer_32, Get_Integer_64.
      Object_Id,
      --  Send_Object_Id.
      Storage_Offset,
      --  Send_Storage_Offset.
      Not_A_Word);
      --  Not passed in data words.

   type Type_Info is record
      Category       : Types.Category := Unknown;
      Encoding       : Types.Encoding := Not_A_Word;
      Ada_Name       : Unbounded_String;
      --  The Ada type. For an interface, its client type.
      Unit           : Unbounded_String;
      --  The unit that declares Ada_Name, or "" for Standard.
      Interface_Name : Unbounded_String;
      --  For an interface, its Ada name.
      Signed_Root    : Boolean := False;
      --  For a Converted type, True if it is derived, through any number
      --  of derived types, from Integer_32 or Integer_64, so that its
      --  values can be negative (idle#118).
      Machine_Root   : Boolean := False;
      --  For a Converted type, True if it is derived, through any number
      --  of derived types, from Word, which is as wide as the machine's
      --  word (rose#1770).
   end record;

   function Is_Machine_Word (Info : Type_Info) return Boolean
   is (Info.Machine_Root
       or else (Info.Encoding = Native
                and then To_String (Info.Ada_Name) = "Rose.Words.Word"));
   --  True if Info is Word, or derived from it: 32 bits on i686 and 64 on
   --  x86_64 (rose#1770).

   function Resolve
     (Owner     : Idle.Syntax.Interface_Declaration;
      Reference : Idle.Syntax.Type_Reference;
      User      : Boolean := False)
      return Type_Info;
   --  The type named by Reference in a subprogram of Owner. Owner's own
   --  types are found first, then those of its ancestors, and then the
   --  predefined types. Category is Unknown if there is no such type.
   --  For the user target (User), Stream_Element_Array,
   --  Stream_Element_Offset and Stream_Element_Count are the types of
   --  Ada.Streams (idle#77); for the kernel target, whose run-time system
   --  has no Ada.Streams, they are other names for the types of
   --  System.Storage_Elements.

   function Is_Stream_Array (Info : Type_Info) return Boolean
   is (Info.Category = Storage_Value
       and then To_String (Info.Ada_Name)
                  = "Ada.Streams.Stream_Element_Array");
   --  True if Info is Ada.Streams.Stream_Element_Array, which is passed to
   --  Rose.System_Calls through a Storage_Array at the same address.

   function Is_Offset (Info : Type_Info) return Boolean
   is (To_String (Info.Ada_Name)
         in "System.Storage_Elements.Storage_Offset"
          | "Ada.Streams.Stream_Element_Offset");
   --  True if Info is Storage_Offset or Stream_Element_Offset, the type of
   --  an index of a Storage_Array or Stream_Element_Array. An out one
   --  just after an out array is that array's Last (#93).

   function Words (Info : Type_Info) return Natural
   is (case Info.Category is
          when Word_Value        => 1,
          when Double_Word_Value => 2,
          when others            => 0);
   --  The number of data words a value of Info takes on i686, which has
   --  the most: the limit of eight is counted with this.

   type Word_Position is record
      Words        : Natural := 0;
      Double_Words : Natural := 0;
   end record;
   --  Where a data word is: after Words values of one word, and
   --  Double_Words 64-bit values, which take Rose.Invocation.Word_64_Words
   --  data words each: two on i686 and one on x86_64 (rose#1770). The
   --  code that idle generates is the same for both.

   First_Word : constant Word_Position := (0, 0);

   function "+" (Position : Word_Position; Words : Natural)
                 return Word_Position
   is ((Position.Words + Words, Position.Double_Words));
   --  The position Words one-word values after Position.

   function Next (Position : Word_Position; Info : Type_Info)
                  return Word_Position
   is ((Position.Words + (if Info.Category = Word_Value then 1 else 0),
        Position.Double_Words
        + (if Info.Category = Double_Word_Value then 1 else 0)));
   --  The position after a value of Info at Position.

   function Position_Expression
     (Factory  : in out Syn.Factory.Factory;
      Position : Word_Position;
      As_Index : Boolean := True)
      return not null Syn.Node_Access;
   --  The index of the data word at Position: a literal if no 64-bit value
   --  comes before it, and otherwise one that adds
   --  Rose.Invocation.Word_64_Words for each. A sum or a product has the
   --  type of its operator, so as an index (As_Index) it is converted to
   --  Rose.Invocation.Parameter_Word_Index, whose operators the generated
   --  code doesn't see; a count is a Natural, which needs no conversion.

   function Is_Buffer (Info : Type_Info) return Boolean
   is (Info.Category in String_Value | Storage_Value | Record_Value);

   function Packs_Buffers
     (Owner : Idle.Syntax.Interface_Declaration;
      Item  : Idle.Syntax.Subprogram)
      return Boolean;
   --  True if Item, a subprogram of Owner, has more than one in argument
   --  that is a string or an array. They travel in the one invocation
   --  buffer as items: each is its length in four bytes, little-endian,
   --  then its bytes, padded to a multiple of four (idle#58).

   function Object_Unit (Info : Type_Info) return String
   is ("Rose.Interfaces." & To_String (Info.Interface_Name))
     with Pre => Info.Category = Interface_Value;
   --  For the user target: the package that declares the object type of
   --  the interface Info.

   function Object_Class (Info : Type_Info) return String
   is (Object_Unit (Info) & "."
       & Idle.Names.Simple_Name (To_String (Info.Interface_Name))
       & "_Object'Class")
     with Pre => Info.Category = Interface_Value;
   --  The class-wide object type of the interface Info.

   function Cap_Function (Info : Type_Info) return String
   is (Idle.Names.Simple_Name (To_String (Info.Interface_Name)) & "_Cap")
     with Pre => Info.Category = Interface_Value;
   --  The function of an object that returns its cap for the interface
   --  Info.

   function Uses_Words_Unit
     (Info    : Type_Info;
      Decoded : Boolean;
      Sent    : Boolean := True)
      return Boolean
   is ((Info.Encoding = Converted and then Sent)
       or else (Info.Encoding = Boolean_Word and then Decoded));
   --  True if the code that sends a value of Info (Sent), or that decodes
   --  one (Decoded), names Rose.Words. A Boolean is sent without it, and
   --  a converted value is decoded without it.

   function Compares_Words
     (Info    : Type_Info;
      Decoded : Boolean)
      return Boolean
   is (Info.Encoding = Boolean_Word and then Decoded);
   --  True if the code that decodes a value of Info (Decoded) compares a
   --  data word with zero, so that the body needs "use type
   --  Rose.Words.Word_32" for the comparison to be visible. A body that
   --  only sends Booleans doesn't, and the clause would have no effect.

   function Send
     (Factory : in out Syn.Factory.Factory;
      Info    : Type_Info;
      Params  : String;
      Value   : String)
      return not null Syn.Node_Access
     with Pre => Info.Category in Word_Value | Double_Word_Value;
   --  A statement that sends Value, of type Info, in the record Params.

   function Decode
     (Factory : in out Syn.Factory.Factory;
      Info    : Type_Info;
      Params  : String;
      Index   : Word_Position)
      return not null Syn.Node_Access
     with Pre => Info.Category in Word_Value | Double_Word_Value;
   --  An expression for the value of type Info at data word Index of the
   --  record Params.

end Idle.Targets.Kernel.Types;
