with Rose.Capabilities;
with Rose.Objects;
with Rose.Server;
with System.Storage_Elements;

package Rose.Interfaces.Blocks.Server is

   type Size_Handler is access function
     (Id : Rose.Objects.Capability_Identifier)
      return System.Storage_Elements.Storage_Count;

   type Put_Handler is access procedure
     (Id    : Rose.Objects.Capability_Identifier;
      Index : Positive;
      Data  : System.Storage_Elements.Storage_Array);

   procedure Create_Server
     (Server_Context : in out Rose.Server.Server_Context;
      Size           : Size_Handler;
      Put            : Put_Handler;
      Instanced      : Boolean := False);

   procedure Attach_Interface
     (Server_Context : in out Rose.Server.Server_Context;
      Size           : Size_Handler;
      Put            : Put_Handler;
      Instanced      : Boolean := False);

   procedure Publish_Interface
     (Server_Context : in out Rose.Server.Server_Context;
      Size           : Size_Handler;
      Put            : Put_Handler);

   function Get_Size_Cap return Rose.Capabilities.Capability;

   function Get_Put_Cap return Rose.Capabilities.Capability;

   type Owns_Function is access function
     (Identifier : Rose.Objects.Capability_Identifier)
      return Boolean;

   procedure Set_Owns (Owns : Owns_Function);

   procedure Remove_Instance (Identifier : Rose.Objects.Capability_Identifier);

end Rose.Interfaces.Blocks.Server;
