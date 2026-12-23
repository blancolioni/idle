with Rose.Capabilities;
with Rose.Invocation;
with System.Storage_Elements;

package Rose.Interfaces.Blocks.Client is

   type Blocks_Client is private;

   procedure Open_Cap_Set
     (Client : out Blocks_Client;
      Size   : Rose.Capabilities.Capability;
      Put    : Rose.Capabilities.Capability);

   procedure Open
     (Client        : out Blocks_Client;
      Interface_Cap : Rose.Capabilities.Capability);

   procedure Close (Client : in out Blocks_Client);

   function Size
     (Item : Blocks_Client)
      return System.Storage_Elements.Storage_Count;

   procedure Put
     (Item  : Blocks_Client;
      Index : Positive;
      Data  : System.Storage_Elements.Storage_Array);

   function Get_Interface_Cap
     (Item : Blocks_Client)
      return Rose.Capabilities.Capability;

   function Get_Size_Cap
     (Item : Blocks_Client)
      return Rose.Capabilities.Capability;

   function Has_Size_Operation (Item : Blocks_Client) return Boolean;

   function Get_Put_Cap
     (Item : Blocks_Client)
      return Rose.Capabilities.Capability;

   function Has_Put_Operation (Item : Blocks_Client) return Boolean;

   function Has_Error return Boolean;

   function Get_Last_Error return Rose.Invocation.Invocation_Error;

private

   type Blocks_Client is record
      Is_Open       : Boolean := False;
      Interface_Cap : Rose.Capabilities.Capability :=
        Rose.Capabilities.Null_Capability;
      Size          : Rose.Capabilities.Capability :=
        Rose.Capabilities.Null_Capability;
      Put           : Rose.Capabilities.Capability :=
        Rose.Capabilities.Null_Capability;
   end record;

end Rose.Interfaces.Blocks.Client;
