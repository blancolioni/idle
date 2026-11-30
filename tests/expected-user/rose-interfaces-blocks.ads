with Ada.Streams;
with Rose.Capabilities;
with Rose.Objects;
with System.Storage_Elements;

package Rose.Interfaces.Blocks is

   Blocks_Interface : constant Rose.Objects.Endpoint_Id :=
     16#4DB1_9FFB_8FEE_6243#;

   Size_Endpoint    : constant Rose.Objects.Endpoint_Id :=
     16#ED92_53F9_9279_7F3E#;

   Put_Endpoint     : constant Rose.Objects.Endpoint_Id :=
     16#418D_BE3D_1CCC_D13D#;

   Size_Index       : constant := 0;

   Put_Index        : constant := 1;

   Subprogram_Count : constant := 2;

   type Blocks_Object is limited interface;

   function Blocks_Cap
     (Item : in out Blocks_Object)
      return Rose.Capabilities.Capability is abstract;

   function Size
     (Item : in out Blocks_Object)
      return System.Storage_Elements.Storage_Count is abstract;

   procedure Put
     (Item  : in out Blocks_Object;
      Index : Positive;
      Data  : Ada.Streams.Stream_Element_Array) is abstract;

end Rose.Interfaces.Blocks;
