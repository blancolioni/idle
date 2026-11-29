with Rose.Lists.Values;

package body Rose.Interfaces.Core.Units is

   -----------
   -- Image --
   -----------

   function Image
     (Item : Bytes)
      return String
   is (Rose.Lists.Values.Unsigned_Image
     (Standard.Interfaces.Unsigned_64 (Item)));

   -----------
   -- Image --
   -----------

   function Image
     (Item : Duration)
      return String
   is (Rose.Lists.Values.Signed_Image (Standard.Interfaces.Integer_64 (Item)));

   -----------
   -- Image --
   -----------

   function Image
     (Item : Time)
      return String
   is (Rose.Lists.Values.Unsigned_Image
     (Standard.Interfaces.Unsigned_64 (Item)));

   -----------
   -- Image --
   -----------

   function Image
     (Item : Percent)
      return String
   is (Rose.Lists.Values.Unsigned_Image
     (Standard.Interfaces.Unsigned_64 (Item)));

   -----------
   -- Image --
   -----------

   function Image
     (Item : Unit_Kind)
      return String
   is (Rose.Lists.Values.Literal_Image (Unit_Kind'Pos (Item), "size time"));

   -----------
   -- Value --
   -----------

   function Value (Text : String) return Bytes is
   begin
      return Bytes (Rose.Lists.Values.Unsigned_Value (Text));
   exception
      when Constraint_Error =>
         raise Rose.Lists.Format_Error with "a number is out of range";
   end Value;

   -----------
   -- Value --
   -----------

   function Value (Text : String) return Duration is
   begin
      return Duration (Rose.Lists.Values.Signed_Value (Text));
   exception
      when Constraint_Error =>
         raise Rose.Lists.Format_Error with "a number is out of range";
   end Value;

   -----------
   -- Value --
   -----------

   function Value (Text : String) return Time is
   begin
      return Time (Rose.Lists.Values.Unsigned_Value (Text));
   exception
      when Constraint_Error =>
         raise Rose.Lists.Format_Error with "a number is out of range";
   end Value;

   -----------
   -- Value --
   -----------

   function Value (Text : String) return Percent is
   begin
      return Percent (Rose.Lists.Values.Unsigned_Value (Text));
   exception
      when Constraint_Error =>
         raise Rose.Lists.Format_Error with "a number is out of range";
   end Value;

   -----------
   -- Value --
   -----------

   function Value
     (Text : String)
      return Unit_Kind
   is (Unit_Kind'Val (Rose.Lists.Values.Literal_Position (Text, "size time")));

end Rose.Interfaces.Core.Units;
