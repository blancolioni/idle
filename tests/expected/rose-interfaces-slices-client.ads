with Rose.Capabilities;
with Rose.Invocation;
with System.Storage_Elements;

package Rose.Interfaces.Slices.Client is

   type Slices_Client is private;

   procedure Open_Cap_Set
     (Client       : out Slices_Client;
      Read         : Rose.Capabilities.Capability;
      Read_Storage : Rose.Capabilities.Capability;
      Read_Count   : Rose.Capabilities.Capability;
      Position     : Rose.Capabilities.Capability);

   procedure Open
     (Client        : out Slices_Client;
      Interface_Cap : Rose.Capabilities.Capability);

   procedure Close (Client : in out Slices_Client);

   procedure Read
     (Item   : Slices_Client;
      Buffer : out System.Storage_Elements.Storage_Array;
      Last   : out System.Storage_Elements.Storage_Offset);

   procedure Read_Storage
     (Item : Slices_Client;
      Data : out System.Storage_Elements.Storage_Array;
      Last : out System.Storage_Elements.Storage_Offset);

   procedure Read_Count
     (Item   : Slices_Client;
      Buffer : out System.Storage_Elements.Storage_Array;
      Count  : out System.Storage_Elements.Storage_Count);

   procedure Position
     (Item   : Slices_Client;
      Offset : out System.Storage_Elements.Storage_Offset);

   function Get_Interface_Cap
     (Item : Slices_Client)
      return Rose.Capabilities.Capability;

   function Get_Read_Cap
     (Item : Slices_Client)
      return Rose.Capabilities.Capability;

   function Has_Read_Operation (Item : Slices_Client) return Boolean;

   function Get_Read_Storage_Cap
     (Item : Slices_Client)
      return Rose.Capabilities.Capability;

   function Has_Read_Storage_Operation (Item : Slices_Client) return Boolean;

   function Get_Read_Count_Cap
     (Item : Slices_Client)
      return Rose.Capabilities.Capability;

   function Has_Read_Count_Operation (Item : Slices_Client) return Boolean;

   function Get_Position_Cap
     (Item : Slices_Client)
      return Rose.Capabilities.Capability;

   function Has_Position_Operation (Item : Slices_Client) return Boolean;

   function Has_Error return Boolean;

   function Get_Last_Error return Rose.Invocation.Invocation_Error;

private

   type Slices_Client is record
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
