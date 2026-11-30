with Rose.Capabilities;
with Rose.Objects;
with Rose.Server;

package Rose.Interfaces.Endpoints.Server is

   type Find_Handler is access function
     (Id   : Rose.Objects.Capability_Identifier;
      Kind : Rose.Objects.Endpoint_Id)
      return Natural;

   type Forget_Handler is access procedure
     (Id   : Rose.Objects.Capability_Identifier;
      Kind : Rose.Objects.Endpoint_Id);

   procedure Create_Server
     (Server_Context : in out Rose.Server.Server_Context;
      Find           : Find_Handler;
      Forget         : Forget_Handler;
      Instanced      : Boolean := False);

   procedure Attach_Interface
     (Server_Context : in out Rose.Server.Server_Context;
      Find           : Find_Handler;
      Forget         : Forget_Handler;
      Instanced      : Boolean := False);

   procedure Publish_Interface
     (Server_Context : in out Rose.Server.Server_Context;
      Find           : Find_Handler;
      Forget         : Forget_Handler);

   function Get_Find_Cap return Rose.Capabilities.Capability;

   function Get_Forget_Cap return Rose.Capabilities.Capability;

   type Owns_Function is access function
     (Identifier : Rose.Objects.Capability_Identifier)
      return Boolean;

   procedure Set_Owns (Owns : Owns_Function);

   procedure Remove_Instance (Identifier : Rose.Objects.Capability_Identifier);

end Rose.Interfaces.Endpoints.Server;
