with Rose.Lists.Text;
with Rose.Lists.Values;

package body Rose.Interfaces.Editor is

   use Standard.Interfaces;

   use System.Storage_Elements;

   procedure Put_Word_32
     (Buffer : in out Storage_Array;
      Last   : in out Storage_Offset;
      Value  : Unsigned_32);

   function Get_Word_32
     (Buffer : Storage_Array;
      Last   : in out Storage_Offset)
      return Unsigned_32;

   procedure Put_Header
     (Buffer : in out Storage_Array;
      Start  : Storage_Offset;
      Finish : Storage_Offset;
      Count  : Unsigned_32);

   procedure Put_Word_64
     (Buffer : in out Storage_Array;
      Last   : in out Storage_Offset;
      Value  : Unsigned_64);

   function Get_Word_64
     (Buffer : Storage_Array;
      Last   : in out Storage_Offset)
      return Unsigned_64;

   function Padded (Length : Storage_Count) return Storage_Count;

   procedure Put_String
     (Buffer : in out Storage_Array;
      Last   : in out Storage_Offset;
      Value  : String);

   function Get_String
     (Buffer : Storage_Array;
      Last   : in out Storage_Offset)
      return String;

   function To_Integer_64 (Value : Unsigned_64) return Integer_64;

   ------------------
   -- Dated_Fields --
   ------------------

   function Dated_Fields return System.Storage_Elements.Storage_Array is
      Result : Storage_Array (1 .. 48);
      Last   : Storage_Offset := 0;
   begin
      Put_Word_32 (Result, Last, 1);
      Put_String (Result, Last, "moment");
      Put_String (Result, Last, "integer_64");
      Put_Word_32 (Result, Last, 4);
      Put_String (Result, Last, "");
      Put_Word_32 (Result, Last, 0);
      Put_String (Result, Last, "");
      return Result;
   end Dated_Fields;

   ------------
   -- Decode --
   ------------

   procedure Decode
     (Buffer : System.Storage_Elements.Storage_Array;
      Last   : in out System.Storage_Elements.Storage_Offset;
      Item   : out Location)
   is
      Start  : constant Storage_Offset := Last;
      Header : constant Unsigned_32 := Get_Word_32 (Buffer, Last);
      Finish : constant Storage_Offset :=
        Start + Storage_Offset (Header and 16#FF_FFFF#);
      Count  : constant Unsigned_32 := Shift_Right (Header, 24);
   begin
      if Count < 1 or else (Finish < Last or else Finish > Buffer'Last) then
         raise Constraint_Error;
      end if;
      Item.Path :=
        Ada.Strings.Unbounded.To_Unbounded_String (Get_String (Buffer, Last));
      if Count >= 2 then
         declare
            Word : constant Unsigned_32 := Get_Word_32 (Buffer, Last);
         begin
            Item.Line := Natural (Word);
         end;
      else
         Item.Line := 0;
      end if;
      if Count >= 3 then
         declare
            Word : constant Unsigned_32 := Get_Word_32 (Buffer, Last);
         begin
            Item.Opened := Mode'Val (Word);
         end;
      else
         Item.Opened := Read_Only;
      end if;
      if Last > Finish then
         raise Constraint_Error;
      end if;
      Last := Finish;
   end Decode;

   ------------
   -- Decode --
   ------------

   function Decode
     (Buffer : System.Storage_Elements.Storage_Array)
      return Location
   is
      Last   : Storage_Offset := Buffer'First - 1;
      Result : Location;
   begin
      Decode (Buffer, Last, Result);
      return Result;
   end Decode;

   ------------
   -- Decode --
   ------------

   procedure Decode
     (Buffer : System.Storage_Elements.Storage_Array;
      Last   : in out System.Storage_Elements.Storage_Offset;
      Item   : out Dated)
   is
      Start  : constant Storage_Offset := Last;
      Header : constant Unsigned_32 := Get_Word_32 (Buffer, Last);
      Finish : constant Storage_Offset :=
        Start + Storage_Offset (Header and 16#FF_FFFF#);
      Count  : constant Unsigned_32 := Shift_Right (Header, 24);
   begin
      if Count < 1 or else (Finish < Last or else Finish > Buffer'Last) then
         raise Constraint_Error;
      end if;
      declare
         Word : constant Unsigned_64 := Get_Word_64 (Buffer, Last);
      begin
         Item.Moment := To_Integer_64 (Word);
      end;
      if Last > Finish then
         raise Constraint_Error;
      end if;
      Last := Finish;
   end Decode;

   ------------
   -- Decode --
   ------------

   function Decode
     (Buffer : System.Storage_Elements.Storage_Array)
      return Dated
   is
      Last   : Storage_Offset := Buffer'First - 1;
      Result : Dated;
   begin
      Decode (Buffer, Last, Result);
      return Result;
   end Decode;

   ------------
   -- Decode --
   ------------

   procedure Decode
     (Buffer : System.Storage_Elements.Storage_Array;
      Last   : in out System.Storage_Elements.Storage_Offset;
      Item   : out Note)
   is
      Start  : constant Storage_Offset := Last;
      Header : constant Unsigned_32 := Get_Word_32 (Buffer, Last);
      Finish : constant Storage_Offset :=
        Start + Storage_Offset (Header and 16#FF_FFFF#);
      Count  : constant Unsigned_32 := Shift_Right (Header, 24);
   begin
      if Count < 3 or else (Finish < Last or else Finish > Buffer'Last) then
         raise Constraint_Error;
      end if;
      Item.Path :=
        Ada.Strings.Unbounded.To_Unbounded_String (Get_String (Buffer, Last));
      declare
         Word : constant Unsigned_32 := Get_Word_32 (Buffer, Last);
      begin
         Item.Line := Natural (Word);
      end;
      Item.Text :=
        Ada.Strings.Unbounded.To_Unbounded_String (Get_String (Buffer, Last));
      if Last > Finish then
         raise Constraint_Error;
      end if;
      Last := Finish;
   end Decode;

   ------------
   -- Decode --
   ------------

   function Decode
     (Buffer : System.Storage_Elements.Storage_Array)
      return Note
   is
      Last   : Storage_Offset := Buffer'First - 1;
      Result : Note;
   begin
      Decode (Buffer, Last, Result);
      return Result;
   end Decode;

   ------------
   -- Encode --
   ------------

   procedure Encode
     (Item   : Location;
      Buffer : in out System.Storage_Elements.Storage_Array;
      Last   : in out System.Storage_Elements.Storage_Offset)
   is
      Start : constant Storage_Offset := Last;
   begin
      Last := Last + 4;
      Put_String (Buffer, Last, Ada.Strings.Unbounded.To_String (Item.Path));
      Put_Word_32 (Buffer, Last, Unsigned_32 (Item.Line));
      Put_Word_32 (Buffer, Last, Unsigned_32 (Mode'Pos (Item.Opened)));
      Put_Header (Buffer, Start, Last, 3);
   end Encode;

   ------------
   -- Encode --
   ------------

   function Encode
     (Item : Location)
      return System.Storage_Elements.Storage_Array
   is
      Result : Storage_Array (1 .. Encoded_Length (Item));
      Last   : Storage_Offset := 0;
   begin
      Encode (Item, Result, Last);
      return Result;
   end Encode;

   ------------
   -- Encode --
   ------------

   procedure Encode
     (Item   : Dated;
      Buffer : in out System.Storage_Elements.Storage_Array;
      Last   : in out System.Storage_Elements.Storage_Offset)
   is
      Start : constant Storage_Offset := Last;
   begin
      Last := Last + 4;
      Put_Word_64 (Buffer, Last, Unsigned_64'Mod (Item.Moment));
      Put_Header (Buffer, Start, Last, 1);
   end Encode;

   ------------
   -- Encode --
   ------------

   function Encode
     (Item : Dated)
      return System.Storage_Elements.Storage_Array
   is
      Result : Storage_Array (1 .. Encoded_Length (Item));
      Last   : Storage_Offset := 0;
   begin
      Encode (Item, Result, Last);
      return Result;
   end Encode;

   ------------
   -- Encode --
   ------------

   procedure Encode
     (Item   : Note;
      Buffer : in out System.Storage_Elements.Storage_Array;
      Last   : in out System.Storage_Elements.Storage_Offset)
   is
      Start : constant Storage_Offset := Last;
   begin
      Last := Last + 4;
      Put_String (Buffer, Last, Ada.Strings.Unbounded.To_String (Item.Path));
      Put_Word_32 (Buffer, Last, Unsigned_32 (Item.Line));
      Put_String (Buffer, Last, Ada.Strings.Unbounded.To_String (Item.Text));
      Put_Header (Buffer, Start, Last, 3);
   end Encode;

   ------------
   -- Encode --
   ------------

   function Encode
     (Item : Note)
      return System.Storage_Elements.Storage_Array
   is
      Result : Storage_Array (1 .. Encoded_Length (Item));
      Last   : Storage_Offset := 0;
   begin
      Encode (Item, Result, Last);
      return Result;
   end Encode;

   --------------------
   -- Encoded_Length --
   --------------------

   function Encoded_Length
     (Item : Location)
      return System.Storage_Elements.Storage_Count
   is
   begin
      return 16 + Padded
        (System.Storage_Elements.Storage_Count
           (Ada.Strings.Unbounded.Length (Item.Path)));
   end Encoded_Length;

   --------------------
   -- Encoded_Length --
   --------------------

   function Encoded_Length
     (Item : Dated)
      return System.Storage_Elements.Storage_Count
   is
      pragma Unreferenced (Item);
   begin
      return 12;
   end Encoded_Length;

   --------------------
   -- Encoded_Length --
   --------------------

   function Encoded_Length
     (Item : Note)
      return System.Storage_Elements.Storage_Count
   is
   begin
      return 16 + Padded
        (System.Storage_Elements.Storage_Count
           (Ada.Strings.Unbounded.Length (Item.Path))) + Padded
        (System.Storage_Elements.Storage_Count
           (Ada.Strings.Unbounded.Length (Item.Text)));
   end Encoded_Length;

   ----------------
   -- Get_String --
   ----------------

   function Get_String
     (Buffer : Storage_Array;
      Last   : in out Storage_Offset)
      return String
   is
      Length : constant Storage_Count :=
        Storage_Count (Get_Word_32 (Buffer, Last));
      Bytes  : constant Storage_Array :=
        Buffer ((Last + 1) .. (Last + Length));
      Result : String (1 .. Natural (Length));
      Index  : Natural := 0;
   begin
      for Element of Bytes loop
         Index := Index + 1;
         Result (Index) := Character'Val (Element);
      end loop;
      Last := Last + Padded (Length);
      return Result;
   end Get_String;

   -----------------
   -- Get_Word_32 --
   -----------------

   function Get_Word_32
     (Buffer : Storage_Array;
      Last   : in out Storage_Offset)
      return Unsigned_32
   is
      Result : constant Unsigned_32 :=
        Unsigned_32 (Buffer (Last + 1))
          or Shift_Left (Unsigned_32 (Buffer (Last + 2)), 8)
          or Shift_Left (Unsigned_32 (Buffer (Last + 3)), 16)
          or Shift_Left (Unsigned_32 (Buffer (Last + 4)), 24);
   begin
      Last := Last + 4;
      return Result;
   end Get_Word_32;

   -----------------
   -- Get_Word_64 --
   -----------------

   function Get_Word_64
     (Buffer : Storage_Array;
      Last   : in out Storage_Offset)
      return Unsigned_64
   is
      Low  : constant Unsigned_64 := Unsigned_64 (Get_Word_32 (Buffer, Last));
      High : constant Unsigned_64 := Unsigned_64 (Get_Word_32 (Buffer, Last));
   begin
      return Low or Shift_Left (High, 32);
   end Get_Word_64;

   -----------
   -- Image --
   -----------

   function Image
     (Item : Mode)
      return String
   is (Rose.Lists.Values.Literal_Image
     (Mode'Pos (Item),
      "read_only writable"));

   -----------
   -- Image --
   -----------

   function Image
     (Item : Location)
      return String
   is (Rose.Lists.Text.Image (Location_Fields, Encode (Item)));

   -----------
   -- Image --
   -----------

   function Image
     (Item : Dated)
      return String
   is (Rose.Lists.Text.Image (Dated_Fields, Encode (Item)));

   -----------
   -- Image --
   -----------

   function Image
     (Item : Note)
      return String
   is (Rose.Lists.Text.Image (Note_Fields, Encode (Item)));

   ---------------------
   -- Location_Fields --
   ---------------------

   function Location_Fields return System.Storage_Elements.Storage_Array is
      Result : Storage_Array (1 .. 144);
      Last   : Storage_Offset := 0;
   begin
      Put_Word_32 (Result, Last, 3);
      Put_String (Result, Last, "path");
      Put_String (Result, Last, "string");
      Put_Word_32 (Result, Last, 7);
      Put_String (Result, Last, "line");
      Put_String (Result, Last, "natural");
      Put_Word_32 (Result, Last, 1);
      Put_String (Result, Last, "");
      Put_Word_32 (Result, Last, 0);
      Put_String (Result, Last, "");
      Put_String (Result, Last, "opened");
      Put_String (Result, Last, "rose.interfaces.editor.mode");
      Put_Word_32 (Result, Last, 6);
      Put_Word_32 (Result, Last, 2);
      Put_String (Result, Last, "read_only");
      Put_String (Result, Last, "writable");
      return Result;
   end Location_Fields;

   -----------------
   -- Note_Fields --
   -----------------

   function Note_Fields return System.Storage_Elements.Storage_Array is
      Result : Storage_Array (1 .. 88);
      Last   : Storage_Offset := 0;
   begin
      Put_Word_32 (Result, Last, 3);
      Put_String (Result, Last, "path");
      Put_String (Result, Last, "string");
      Put_Word_32 (Result, Last, 7);
      Put_String (Result, Last, "line");
      Put_String (Result, Last, "natural");
      Put_Word_32 (Result, Last, 1);
      Put_String (Result, Last, "");
      Put_Word_32 (Result, Last, 0);
      Put_String (Result, Last, "");
      Put_String (Result, Last, "text");
      Put_String (Result, Last, "string");
      Put_Word_32 (Result, Last, 7);
      return Result;
   end Note_Fields;

   ------------
   -- Padded --
   ------------

   function Padded (Length : Storage_Count) return Storage_Count is
   begin
      return (Length + 3) / 4 * 4;
   end Padded;

   ----------------
   -- Put_Header --
   ----------------

   procedure Put_Header
     (Buffer : in out Storage_Array;
      Start  : Storage_Offset;
      Finish : Storage_Offset;
      Count  : Unsigned_32)
   is
      Position : Storage_Offset := Start;
   begin
      if Finish - Start > 16#FF_FFFF# then
         raise Constraint_Error;
      end if;
      Put_Word_32
        (Buffer,
         Position,
         Unsigned_32 (Finish - Start) or Shift_Left (Count, 24));
   end Put_Header;

   ----------------
   -- Put_String --
   ----------------

   procedure Put_String
     (Buffer : in out Storage_Array;
      Last   : in out Storage_Offset;
      Value  : String)
   is
      Length  : constant Storage_Count := Storage_Count (Value'Length);
      Padding : constant Storage_Count := Padded (Length) - Length;
   begin
      Put_Word_32 (Buffer, Last, Unsigned_32 (Length));
      for Ch of Value loop
         Last := Last + 1;
         Buffer (Last) := Character'Pos (Ch);
      end loop;
      for Element of Buffer ((Last + 1) .. (Last + Padding)) loop
         Element := 0;
      end loop;
      Last := Last + Padding;
   end Put_String;

   -----------------
   -- Put_Word_32 --
   -----------------

   procedure Put_Word_32
     (Buffer : in out Storage_Array;
      Last   : in out Storage_Offset;
      Value  : Unsigned_32)
   is
   begin
      Buffer (Last + 1) := Storage_Element (Value and 16#FF#);
      Buffer (Last + 2) := Storage_Element (Shift_Right (Value, 8) and 16#FF#);
      Buffer (Last + 3) :=
        Storage_Element (Shift_Right (Value, 16) and 16#FF#);
      Buffer (Last + 4) := Storage_Element (Shift_Right (Value, 24));
      Last := Last + 4;
   end Put_Word_32;

   -----------------
   -- Put_Word_64 --
   -----------------

   procedure Put_Word_64
     (Buffer : in out Storage_Array;
      Last   : in out Storage_Offset;
      Value  : Unsigned_64)
   is
   begin
      Put_Word_32 (Buffer, Last, Unsigned_32 (Value and 16#FFFF_FFFF#));
      Put_Word_32 (Buffer, Last, Unsigned_32 (Shift_Right (Value, 32)));
   end Put_Word_64;

   --------------
   -- To_Dated --
   --------------

   function To_Dated (Item : Rose.Interfaces.Finder.File_Info) return Dated is
      Result : Dated;
   begin
      Result.Moment := Item.Modified;
      return Result;
   end To_Dated;

   --------------
   -- To_Dated --
   --------------

   function To_Dated (Item : Rose.Interfaces.Search.Grep_Match) return Dated is
      pragma Unreferenced (Item);
      Result : Dated;
   begin
      Result.Moment := 0;
      return Result;
   end To_Dated;

   ----------------------
   -- To_Dated_Created --
   ----------------------

   function To_Dated_Created
     (Item : Rose.Interfaces.Finder.File_Info)
      return Dated
   is
      Result : Dated;
   begin
      Result.Moment := Item.Created;
      return Result;
   end To_Dated_Created;

   -------------------
   -- To_Integer_64 --
   -------------------

   function To_Integer_64 (Value : Unsigned_64) return Integer_64 is
   begin
      if Value <= 16#7FFF_FFFF_FFFF_FFFF# then
         return Integer_64 (Value);
      else
         return -Integer_64 (not Value) - 1;
      end if;
   end To_Integer_64;

   -----------------
   -- To_Location --
   -----------------

   function To_Location
     (Item : Rose.Interfaces.Search.Grep_Match)
      return Location
   is
      Result : Location;
   begin
      Result.Path := Item.Where.File;
      Result.Line := Item.Where.Line;
      Result.Opened := Writable;
      return Result;
   end To_Location;

   -----------------
   -- To_Location --
   -----------------

   function To_Location
     (Item : Rose.Interfaces.Finder.File_Info)
      return Location
   is
      Result : Location;
   begin
      Result.Path := Item.Name;
      return Result;
   end To_Location;

   -----------------
   -- To_Location --
   -----------------

   function To_Location (Item : Note) return Location is
      Result : Location;
   begin
      Result.Path := Item.Path;
      Result.Line := Item.Line;
      return Result;
   end To_Location;

   -----------
   -- Value --
   -----------

   function Value
     (Text : String)
      return Mode
   is (Mode'Val
     (Rose.Lists.Values.Literal_Position (Text, "read_only writable")));

   -----------
   -- Value --
   -----------

   function Value (Text : String) return Location is
      Defaults : constant Location := (others => <>);
   begin
      return Decode
        (Rose.Lists.Text.Value
           (Location_Fields,
            Text,
            Encode (Defaults),
            "path "));
   exception
      when Constraint_Error =>
         raise Rose.Lists.Format_Error with "a field is out of range";
   end Value;

   -----------
   -- Value --
   -----------

   function Value (Text : String) return Dated is
      Defaults : Dated;
   begin
      Defaults.Moment := Standard.Interfaces.Integer_64'First;
      return Decode
        (Rose.Lists.Text.Value
           (Dated_Fields,
            Text,
            Encode (Defaults),
            "moment "));
   exception
      when Constraint_Error =>
         raise Rose.Lists.Format_Error with "a field is out of range";
   end Value;

   -----------
   -- Value --
   -----------

   function Value (Text : String) return Note is
      Defaults : Note;
   begin
      Defaults.Line := Natural'First;
      return Decode
        (Rose.Lists.Text.Value
           (Note_Fields,
            Text,
            Encode (Defaults),
            "path line text "));
   exception
      when Constraint_Error =>
         raise Rose.Lists.Format_Error with "a field is out of range";
   end Value;

end Rose.Interfaces.Editor;
