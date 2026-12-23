with Rose.Capabilities;
with Rose.Invocation;
with Rose.Objects;

package Rose.Interfaces.Endpoints.Client is

   type Endpoints_Client is private;

   procedure Open_Cap_Set
     (Client : out Endpoints_Client;
      Find   : Rose.Capabilities.Capability;
      Forget : Rose.Capabilities.Capability);

   procedure Open
     (Client        : out Endpoints_Client;
      Interface_Cap : Rose.Capabilities.Capability);

   procedure Close (Client : in out Endpoints_Client);

   function Find
     (Item : Endpoints_Client;
      Kind : Rose.Objects.Endpoint_Id)
      return Natural;

   procedure Forget (Item : Endpoints_Client; Kind : Rose.Objects.Endpoint_Id);

   function Get_Interface_Cap
     (Item : Endpoints_Client)
      return Rose.Capabilities.Capability;

   function Get_Find_Cap
     (Item : Endpoints_Client)
      return Rose.Capabilities.Capability;

   function Has_Find_Operation (Item : Endpoints_Client) return Boolean;

   function Get_Forget_Cap
     (Item : Endpoints_Client)
      return Rose.Capabilities.Capability;

   function Has_Forget_Operation (Item : Endpoints_Client) return Boolean;

   function Has_Error return Boolean;

   function Get_Last_Error return Rose.Invocation.Invocation_Error;

private

   type Endpoints_Client is record
      Is_Open       : Boolean := False;
      Interface_Cap : Rose.Capabilities.Capability :=
        Rose.Capabilities.Null_Capability;
      Find          : Rose.Capabilities.Capability :=
        Rose.Capabilities.Null_Capability;
      Forget        : Rose.Capabilities.Capability :=
        Rose.Capabilities.Null_Capability;
   end record;

end Rose.Interfaces.Endpoints.Client;
