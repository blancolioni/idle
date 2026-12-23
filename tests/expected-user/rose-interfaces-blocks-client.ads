with Ada.Streams;
with Rose.Capabilities;
with System.Storage_Elements;

package Rose.Interfaces.Blocks.Client is

   type Blocks_Client is
     limited new Rose.Interfaces.Blocks.Blocks_Object
     with private;

   procedure Open_Cap_Set
     (Client : out Blocks_Client;
      Size   : Rose.Capabilities.Capability;
      Put    : Rose.Capabilities.Capability);

   procedure Open
     (Client        : out Blocks_Client;
      Interface_Cap : Rose.Capabilities.Capability);

   function From_Cap (Cap : Rose.Capabilities.Capability) return Blocks_Client;

   procedure Close (Client : in out Blocks_Client);

   overriding function Size
     (Item : in out Blocks_Client)
      return System.Storage_Elements.Storage_Count;

   overriding procedure Put
     (Item  : in out Blocks_Client;
      Index : Positive;
      Data  : Ada.Streams.Stream_Element_Array);

   overriding function Blocks_Cap
     (Item : in out Blocks_Client)
      return Rose.Capabilities.Capability;

   function Get_Interface_Cap
     (Item : Blocks_Client)
      return Rose.Capabilities.Capability;

   function Get_Size_Cap
     (Item : in out Blocks_Client)
      return Rose.Capabilities.Capability;

   function Has_Size_Operation (Item : in out Blocks_Client) return Boolean;

   function Get_Put_Cap
     (Item : in out Blocks_Client)
      return Rose.Capabilities.Capability;

   function Has_Put_Operation (Item : in out Blocks_Client) return Boolean;

private

   type Blocks_Client is
     limited new Rose.Interfaces.Blocks.Blocks_Object
   with record
      Is_Open       : Boolean := False;
      Interface_Cap : Rose.Capabilities.Capability :=
        Rose.Capabilities.Null_Capability;
      Size          : Rose.Capabilities.Capability :=
        Rose.Capabilities.Null_Capability;
      Put           : Rose.Capabilities.Capability :=
        Rose.Capabilities.Null_Capability;
   end record;

end Rose.Interfaces.Blocks.Client;
