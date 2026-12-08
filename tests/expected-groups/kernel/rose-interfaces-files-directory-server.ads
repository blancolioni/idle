with Rose.Capabilities;
with Rose.Objects;
with Rose.Server;

package Rose.Interfaces.Files.Directory.Server is

   type Entry_Count_Handler is access function
     (Id : Rose.Objects.Capability_Identifier)
      return Natural;

   procedure Create_Server
     (Server_Context : in out Rose.Server.Server_Context;
      Entry_Count    : Entry_Count_Handler;
      Instanced      : Boolean := False);

   procedure Attach_Interface
     (Server_Context : in out Rose.Server.Server_Context;
      Entry_Count    : Entry_Count_Handler;
      Instanced      : Boolean := False);

   procedure Publish_Interface
     (Server_Context : in out Rose.Server.Server_Context;
      Entry_Count    : Entry_Count_Handler);

   function Get_Entry_Count_Cap return Rose.Capabilities.Capability;

   type Owns_Function is access function
     (Identifier : Rose.Objects.Capability_Identifier)
      return Boolean;

   procedure Set_Owns (Owns : Owns_Function);

   procedure Remove_Instance (Identifier : Rose.Objects.Capability_Identifier);

end Rose.Interfaces.Files.Directory.Server;
