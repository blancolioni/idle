with Rose.Capabilities;
with Rose.Objects;
with Rose.Server;
with System.Storage_Elements;

package Rose.Interfaces.Slices.Server is

   type Read_Handler is access procedure
     (Id     : Rose.Objects.Capability_Identifier;
      Buffer : out System.Storage_Elements.Storage_Array;
      Last   : out System.Storage_Elements.Storage_Offset);

   type Read_Storage_Handler is access procedure
     (Id   : Rose.Objects.Capability_Identifier;
      Data : out System.Storage_Elements.Storage_Array;
      Last : out System.Storage_Elements.Storage_Offset);

   type Read_Count_Handler is access procedure
     (Id     : Rose.Objects.Capability_Identifier;
      Buffer : out System.Storage_Elements.Storage_Array;
      Count  : out System.Storage_Elements.Storage_Count);

   type Position_Handler is access procedure
     (Id     : Rose.Objects.Capability_Identifier;
      Offset : out System.Storage_Elements.Storage_Offset);

   procedure Create_Server
     (Server_Context : in out Rose.Server.Server_Context;
      Read           : Read_Handler;
      Read_Storage   : Read_Storage_Handler;
      Read_Count     : Read_Count_Handler;
      Position       : Position_Handler;
      Instanced      : Boolean := False);

   procedure Attach_Interface
     (Server_Context : in out Rose.Server.Server_Context;
      Read           : Read_Handler;
      Read_Storage   : Read_Storage_Handler;
      Read_Count     : Read_Count_Handler;
      Position       : Position_Handler;
      Instanced      : Boolean := False);

   procedure Publish_Interface
     (Server_Context : in out Rose.Server.Server_Context;
      Read           : Read_Handler;
      Read_Storage   : Read_Storage_Handler;
      Read_Count     : Read_Count_Handler;
      Position       : Position_Handler);

   function Get_Read_Cap return Rose.Capabilities.Capability;

   function Get_Read_Storage_Cap return Rose.Capabilities.Capability;

   function Get_Read_Count_Cap return Rose.Capabilities.Capability;

   function Get_Position_Cap return Rose.Capabilities.Capability;

   type Owns_Function is access function
     (Identifier : Rose.Objects.Capability_Identifier)
      return Boolean;

   procedure Set_Owns (Owns : Owns_Function);

   procedure Remove_Instance (Identifier : Rose.Objects.Capability_Identifier);

end Rose.Interfaces.Slices.Server;
