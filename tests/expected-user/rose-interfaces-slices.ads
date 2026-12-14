with Ada.Streams;
with Rose.Capabilities;
with Rose.Objects;
with System.Storage_Elements;

package Rose.Interfaces.Slices is

   Slices_Interface      : constant Rose.Objects.Endpoint_Id :=
     16#B346_3874_E369_50C6#;

   Read_Endpoint         : constant Rose.Objects.Endpoint_Id :=
     16#6B86_90A1_9044_98DE#;

   Read_Storage_Endpoint : constant Rose.Objects.Endpoint_Id :=
     16#8F9F_7198_AD9E_98FA#;

   Read_Count_Endpoint   : constant Rose.Objects.Endpoint_Id :=
     16#1717_CC56_C572_23FE#;

   Position_Endpoint     : constant Rose.Objects.Endpoint_Id :=
     16#2F32_00F0_D5B0_1627#;

   Read_Index            : constant := 0;

   Read_Storage_Index    : constant := 1;

   Read_Count_Index      : constant := 2;

   Position_Index        : constant := 3;

   Subprogram_Count      : constant := 4;

   type Slices_Object is limited interface;

   function Slices_Cap
     (Item : in out Slices_Object)
      return Rose.Capabilities.Capability is abstract;

   procedure Read
     (Item   : in out Slices_Object;
      Buffer : out Ada.Streams.Stream_Element_Array;
      Last   : out Ada.Streams.Stream_Element_Offset) is abstract;

   procedure Read_Storage
     (Item : in out Slices_Object;
      Data : out System.Storage_Elements.Storage_Array;
      Last : out System.Storage_Elements.Storage_Offset) is abstract;

   procedure Read_Count
     (Item   : in out Slices_Object;
      Buffer : out Ada.Streams.Stream_Element_Array;
      Count  : out Ada.Streams.Stream_Element_Count) is abstract;

   procedure Position
     (Item   : in out Slices_Object;
      Offset : out Ada.Streams.Stream_Element_Offset) is abstract;

end Rose.Interfaces.Slices;
