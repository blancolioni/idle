with Ada.Streams;
with Rose.Capabilities;
with System.Storage_Elements;

package Rose.Interfaces.Slices.Client is

   type Slices_Client is
     limited new Rose.Interfaces.Slices.Slices_Object
     with private;

   procedure Open_Cap_Set
     (Client       : out Slices_Client;
      Read         : Rose.Capabilities.Capability;
      Read_Storage : Rose.Capabilities.Capability;
      Read_Count   : Rose.Capabilities.Capability;
      Position     : Rose.Capabilities.Capability);

   procedure Open
     (Client        : out Slices_Client;
      Interface_Cap : Rose.Capabilities.Capability);

   function From_Cap (Cap : Rose.Capabilities.Capability) return Slices_Client;

   procedure Close (Client : in out Slices_Client);

   overriding procedure Read
     (Item   : in out Slices_Client;
      Buffer : out Ada.Streams.Stream_Element_Array;
      Last   : out Ada.Streams.Stream_Element_Offset);

   overriding procedure Read_Storage
     (Item : in out Slices_Client;
      Data : out System.Storage_Elements.Storage_Array;
      Last : out System.Storage_Elements.Storage_Offset);

   overriding procedure Read_Count
     (Item   : in out Slices_Client;
      Buffer : out Ada.Streams.Stream_Element_Array;
      Count  : out Ada.Streams.Stream_Element_Count);

   overriding procedure Position
     (Item   : in out Slices_Client;
      Offset : out Ada.Streams.Stream_Element_Offset);

   overriding function Slices_Cap
     (Item : in out Slices_Client)
      return Rose.Capabilities.Capability;

   function Get_Interface_Cap
     (Item : Slices_Client)
      return Rose.Capabilities.Capability;

   function Get_Read_Cap
     (Item : in out Slices_Client)
      return Rose.Capabilities.Capability;

   function Has_Read_Operation (Item : in out Slices_Client) return Boolean;

   function Get_Read_Storage_Cap
     (Item : in out Slices_Client)
      return Rose.Capabilities.Capability;

   function Has_Read_Storage_Operation
     (Item : in out Slices_Client)
      return Boolean;

   function Get_Read_Count_Cap
     (Item : in out Slices_Client)
      return Rose.Capabilities.Capability;

   function Has_Read_Count_Operation
     (Item : in out Slices_Client)
      return Boolean;

   function Get_Position_Cap
     (Item : in out Slices_Client)
      return Rose.Capabilities.Capability;

   function Has_Position_Operation
     (Item : in out Slices_Client)
      return Boolean;

private

   type Slices_Client is
     limited new Rose.Interfaces.Slices.Slices_Object
   with record
      Is_Open       : Boolean := False;
      Interface_Cap : Rose.Capabilities.Capability :=
        Rose.Capabilities.Null_Capability;
      Read          : Rose.Capabilities.Capability :=
        Rose.Capabilities.Null_Capability;
      Read_Storage  : Rose.Capabilities.Capability :=
        Rose.Capabilities.Null_Capability;
      Read_Count    : Rose.Capabilities.Capability :=
        Rose.Capabilities.Null_Capability;
      Position      : Rose.Capabilities.Capability :=
        Rose.Capabilities.Null_Capability;
   end record;

end Rose.Interfaces.Slices.Client;
