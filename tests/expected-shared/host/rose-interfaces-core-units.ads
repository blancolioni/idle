with Interfaces;
with Rose.Capabilities;
with Rose.Objects;
with Rose.Words;

package Rose.Interfaces.Core.Units is

   type Bytes is new Rose.Words.Word_64;

   type Duration is new Standard.Interfaces.Integer_64;

   type Time is new Rose.Words.Word_64;

   type Percent is range 0 .. 100;

   type Unit_Kind is (Size, Time);

   function Image (Item : Bytes) return String;

   function Value (Text : String) return Bytes;

   function Image (Item : Duration) return String;

   function Value (Text : String) return Duration;

   function Image (Item : Time) return String;

   function Value (Text : String) return Time;

   function Image (Item : Percent) return String;

   function Value (Text : String) return Percent;

   function Image (Item : Unit_Kind) return String;

   function Value (Text : String) return Unit_Kind;

   Units_Interface  : constant Rose.Objects.Endpoint_Id :=
     16#E245_8E22_1EC7_813F#;

   Subprogram_Count : constant := 0;

   type Units_Object is limited interface;

   function Units_Cap
     (Item : in out Units_Object)
      return Rose.Capabilities.Capability is abstract;

end Rose.Interfaces.Core.Units;
