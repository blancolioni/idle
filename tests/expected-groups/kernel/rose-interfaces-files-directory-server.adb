with Rose.Invocation;
with Rose.System_Calls;

package body Rose.Interfaces.Files.Directory.Server is

   Server_Instance   : Rose.Server.Server_Instance;

   Local_Entry_Count : Entry_Count_Handler;

   Entry_Count_Cap   : Rose.Capabilities.Capability :=
     Rose.Capabilities.Null_Capability;

   Published_Cap     : Rose.Capabilities.Capability :=
     Rose.Capabilities.Null_Capability;

   Local_Owns        : Owns_Function := null;

   ---------------------
   -- Owns_Identifier --
   ---------------------

   function Owns_Identifier
     (Identifier : Rose.Objects.Capability_Identifier)
      return Boolean
   is (Local_Owns = null or else Local_Owns (Identifier));

   procedure Handle_Get_Directory_Interface
     (Parameters : in out Rose.Invocation.Invocation_Record);

   procedure Handle_Entry_Count
     (Parameters : in out Rose.Invocation.Invocation_Record);

   ----------------------
   -- Attach_Interface --
   ----------------------

   procedure Attach_Interface
     (Server_Context : in out Rose.Server.Server_Context;
      Entry_Count    : Entry_Count_Handler;
      Instanced      : Boolean := False)
   is
   begin
      Local_Entry_Count := Entry_Count;
      Rose.Server.Register_Handler
        (Server_Context,
         Directory_Interface,
         Handle_Get_Directory_Interface'Access,
         Owns_Identifier'Access);
      if not Instanced then
         Entry_Count_Cap := Rose.Server.Create_Endpoint (Entry_Count_Endpoint);
         Rose.Server.Create_Anonymous_Endpoint (Directory_Interface);
      end if;
      Rose.Server.Register_Handler
        (Server_Context,
         Entry_Count_Endpoint,
         Handle_Entry_Count'Access,
         Owns_Identifier'Access);
      Rose.Server.Declare_Members
        (Directory_Interface,
         (1 => Entry_Count_Endpoint));
   end Attach_Interface;

   -------------------
   -- Create_Server --
   -------------------

   procedure Create_Server
     (Server_Context : in out Rose.Server.Server_Context;
      Entry_Count    : Entry_Count_Handler;
      Instanced      : Boolean := False)
   is
   begin
      Attach_Interface (Server_Context, Entry_Count, Instanced);
   end Create_Server;

   -------------------------
   -- Get_Entry_Count_Cap --
   -------------------------

   function Get_Entry_Count_Cap
      return Rose.Capabilities.Capability
   is (Entry_Count_Cap);

   ------------------------
   -- Handle_Entry_Count --
   ------------------------

   procedure Handle_Entry_Count
     (Parameters : in out Rose.Invocation.Invocation_Record)
   is
      Result : constant Natural := Local_Entry_Count (Parameters.Identifier);
   begin
      Rose.System_Calls.Initialize_Reply (Parameters, Parameters.Reply_Cap);
      Rose.System_Calls.Send_Word (Parameters, Result);
   end Handle_Entry_Count;

   ------------------------------------
   -- Handle_Get_Directory_Interface --
   ------------------------------------

   procedure Handle_Get_Directory_Interface
     (Parameters : in out Rose.Invocation.Invocation_Record)
   is
   begin
      Rose.System_Calls.Initialize_Reply (Parameters, Parameters.Reply_Cap);
      Rose.System_Calls.Send_Error
        (Parameters,
         Rose.Invocation.Invalid_Operation);
   end Handle_Get_Directory_Interface;

   -----------------------
   -- Publish_Interface --
   -----------------------

   procedure Publish_Interface
     (Server_Context : in out Rose.Server.Server_Context;
      Entry_Count    : Entry_Count_Handler)
   is
   begin
      Local_Entry_Count := Entry_Count;
      Entry_Count_Cap := Rose.Server.Create_Endpoint (Entry_Count_Endpoint);
      Published_Cap := Rose.Server.Create_Endpoint (Directory_Interface);
      Rose.Server.Register_Handler
        (Server_Context,
         Directory_Interface,
         Handle_Get_Directory_Interface'Access,
         Owns_Identifier'Access);
      Rose.Server.Register_Handler
        (Server_Context,
         Entry_Count_Endpoint,
         Handle_Entry_Count'Access,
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

end Rose.Interfaces.Files.Directory.Server;
