with Rose.Capabilities;
with Rose.Objects;

package Rose.Interfaces.Endpoints.Client is

   type Endpoints_Client is
     limited new Rose.Interfaces.Endpoints.Endpoints_Object
     with private;

   procedure Open_Cap_Set
     (Client : out Endpoints_Client;
      Find   : Rose.Capabilities.Capability;
      Forget : Rose.Capabilities.Capability);

   procedure Open
     (Client        : out Endpoints_Client;
      Interface_Cap : Rose.Capabilities.Capability);

   function From_Cap
     (Cap : Rose.Capabilities.Capability)
      return Endpoints_Client;

   procedure Close (Client : in out Endpoints_Client);

   overriding function Find
     (Item : in out Endpoints_Client;
      Kind : Rose.Objects.Endpoint_Id)
      return Natural;

   overriding procedure Forget
     (Item : in out Endpoints_Client;
      Kind : Rose.Objects.Endpoint_Id);

   overriding function Endpoints_Cap
     (Item : in out Endpoints_Client)
      return Rose.Capabilities.Capability;

   function Get_Interface_Cap
     (Item : Endpoints_Client)
      return Rose.Capabilities.Capability;

   function Get_Find_Cap
     (Item : in out Endpoints_Client)
      return Rose.Capabilities.Capability;

   function Has_Find_Operation (Item : in out Endpoints_Client) return Boolean;

   function Get_Forget_Cap
     (Item : in out Endpoints_Client)
      return Rose.Capabilities.Capability;

   function Has_Forget_Operation
     (Item : in out Endpoints_Client)
      return Boolean;

private

   type Endpoints_Client is
     limited new Rose.Interfaces.Endpoints.Endpoints_Object
   with record
      Is_Open       : Boolean := False;
      Interface_Cap : Rose.Capabilities.Capability :=
        Rose.Capabilities.Null_Capability;
      Find          : Rose.Capabilities.Capability :=
        Rose.Capabilities.Null_Capability;
      Forget        : Rose.Capabilities.Capability :=
        Rose.Capabilities.Null_Capability;
   end record;

end Rose.Interfaces.Endpoints.Client;
