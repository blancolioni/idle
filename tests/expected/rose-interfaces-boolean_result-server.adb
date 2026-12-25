with Rose.Invocation;
with Rose.System_Calls;

package body Rose.Interfaces.Boolean_Result.Server is

   Server_Instance : Rose.Server.Server_Instance;

   Local_Is_Ready  : Is_Ready_Handler;

   Is_Ready_Cap    : Rose.Capabilities.Capability :=
     Rose.Capabilities.Null_Capability;

   Published_Cap   : Rose.Capabilities.Capability :=
     Rose.Capabilities.Null_Capability;

   Local_Owns      : Owns_Function := null;

   ---------------------
   -- Owns_Identifier --
   ---------------------

   function Owns_Identifier
     (Identifier : Rose.Objects.Capability_Identifier)
      return Boolean
   is (Local_Owns = null or else Local_Owns (Identifier));

   procedure Handle_Get_Boolean_Result_Interface
     (Parameters : in out Rose.Invocation.Invocation_Record);

   procedure Handle_Is_Ready
     (Parameters : in out Rose.Invocation.Invocation_Record);

   ----------------------
   -- Attach_Interface --
   ----------------------

   procedure Attach_Interface
     (Server_Context : in out Rose.Server.Server_Context;
      Is_Ready       : Is_Ready_Handler;
      Instanced      : Boolean := False)
   is
   begin
      Local_Is_Ready := Is_Ready;
      Rose.Server.Register_Handler
        (Server_Context,
         Boolean_Result_Interface,
         Handle_Get_Boolean_Result_Interface'Access,
         Owns_Identifier'Access);
      if not Instanced then
         Is_Ready_Cap := Rose.Server.Create_Endpoint (Is_Ready_Endpoint);
         Rose.Server.Create_Anonymous_Endpoint (Boolean_Result_Interface);
      end if;
      Rose.Server.Register_Handler
        (Server_Context,
         Is_Ready_Endpoint,
         Handle_Is_Ready'Access,
         Owns_Identifier'Access);
      Rose.Server.Declare_Members
        (Boolean_Result_Interface,
         (1 => Is_Ready_Endpoint));
   end Attach_Interface;

   -------------------
   -- Create_Server --
   -------------------

   procedure Create_Server
     (Server_Context : in out Rose.Server.Server_Context;
      Is_Ready       : Is_Ready_Handler;
      Instanced      : Boolean := False)
   is
   begin
      Attach_Interface (Server_Context, Is_Ready, Instanced);
   end Create_Server;

   ----------------------
   -- Get_Is_Ready_Cap --
   ----------------------

   function Get_Is_Ready_Cap
      return Rose.Capabilities.Capability
   is (Is_Ready_Cap);

   -----------------------------------------
   -- Handle_Get_Boolean_Result_Interface --
   -----------------------------------------

   procedure Handle_Get_Boolean_Result_Interface
     (Parameters : in out Rose.Invocation.Invocation_Record)
   is
   begin
      Rose.System_Calls.Initialize_Reply (Parameters, Parameters.Reply_Cap);
      Rose.System_Calls.Send_Error
        (Parameters,
         Rose.Invocation.Invalid_Operation);
   end Handle_Get_Boolean_Result_Interface;

   ---------------------
   -- Handle_Is_Ready --
   ---------------------

   procedure Handle_Is_Ready
     (Parameters : in out Rose.Invocation.Invocation_Record)
   is
      Result : constant Boolean := Local_Is_Ready (Parameters.Identifier);
   begin
      Rose.System_Calls.Initialize_Reply (Parameters, Parameters.Reply_Cap);
      Rose.System_Calls.Send_Word (Parameters, Natural (Boolean'Pos (Result)));
   end Handle_Is_Ready;

   -----------------------
   -- Publish_Interface --
   -----------------------

   procedure Publish_Interface
     (Server_Context : in out Rose.Server.Server_Context;
      Is_Ready       : Is_Ready_Handler)
   is
   begin
      Local_Is_Ready := Is_Ready;
      Is_Ready_Cap := Rose.Server.Create_Endpoint (Is_Ready_Endpoint);
      Published_Cap := Rose.Server.Create_Endpoint (Boolean_Result_Interface);
      Rose.Server.Register_Handler
        (Server_Context,
         Boolean_Result_Interface,
         Handle_Get_Boolean_Result_Interface'Access,
         Owns_Identifier'Access);
      Rose.Server.Register_Handler
        (Server_Context,
         Is_Ready_Endpoint,
         Handle_Is_Ready'Access,
         Owns_Identifier'Access);
      Rose.Server.Publish_Interface (Published_Cap);
   end Publish_Interface;

   ---------------------
   -- Remove_Instance --
   ---------------------

   procedure Remove_Instance
     (Identifier : Rose.Objects.Capability_Identifier)
   is
   begin
      Rose.Server.Remove_Instance (Server_Instance, Identifier);
   end Remove_Instance;

   --------------
   -- Set_Owns --
   --------------

   procedure Set_Owns (Owns : Owns_Function) is
   begin
      Local_Owns := Owns;
   end Set_Owns;

end Rose.Interfaces.Boolean_Result.Server;
