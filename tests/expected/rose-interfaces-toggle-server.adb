with Rose.Invocation;
with Rose.System_Calls;
with Rose.Words;

package body Rose.Interfaces.Toggle.Server is

   use type Rose.Words.Word_32;

   Server_Instance : Rose.Server.Server_Instance;

   Local_Is_On     : Is_On_Handler;

   Is_On_Cap       : Rose.Capabilities.Capability :=
     Rose.Capabilities.Null_Capability;

   Local_Switch    : Switch_Handler;

   Switch_Cap      : Rose.Capabilities.Capability :=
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

   procedure Handle_Get_Toggle_Interface
     (Parameters : in out Rose.Invocation.Invocation_Record);

   procedure Handle_Is_On
     (Parameters : in out Rose.Invocation.Invocation_Record);

   procedure Handle_Switch
     (Parameters : in out Rose.Invocation.Invocation_Record);

   ----------------------
   -- Attach_Interface --
   ----------------------

   procedure Attach_Interface
     (Server_Context : in out Rose.Server.Server_Context;
      Is_On          : Is_On_Handler;
      Switch         : Switch_Handler;
      Instanced      : Boolean := False)
   is
   begin
      Local_Is_On := Is_On;
      Local_Switch := Switch;
      Rose.Server.Register_Handler
        (Server_Context,
         Toggle_Interface,
         Handle_Get_Toggle_Interface'Access,
         Owns_Identifier'Access);
      if not Instanced then
         Is_On_Cap := Rose.Server.Create_Endpoint (Is_On_Endpoint);
         Switch_Cap := Rose.Server.Create_Endpoint (Switch_Endpoint);
         Rose.Server.Create_Anonymous_Endpoint (Toggle_Interface);
      end if;
      Rose.Server.Register_Handler
        (Server_Context,
         Is_On_Endpoint,
         Handle_Is_On'Access,
         Owns_Identifier'Access);
      Rose.Server.Register_Handler
        (Server_Context,
         Switch_Endpoint,
         Handle_Switch'Access,
         Owns_Identifier'Access);
      Rose.Server.Declare_Members
        (Toggle_Interface,
         (Is_On_Endpoint,
          Switch_Endpoint));
   end Attach_Interface;

   -------------------
   -- Create_Server --
   -------------------

   procedure Create_Server
     (Server_Context : in out Rose.Server.Server_Context;
      Is_On          : Is_On_Handler;
      Switch         : Switch_Handler;
      Instanced      : Boolean := False)
   is
   begin
      Attach_Interface (Server_Context, Is_On, Switch, Instanced);
   end Create_Server;

   -------------------
   -- Get_Is_On_Cap --
   -------------------

   function Get_Is_On_Cap return Rose.Capabilities.Capability is (Is_On_Cap);

   --------------------
   -- Get_Switch_Cap --
   --------------------

   function Get_Switch_Cap return Rose.Capabilities.Capability is (Switch_Cap);

   ---------------------------------
   -- Handle_Get_Toggle_Interface --
   ---------------------------------

   procedure Handle_Get_Toggle_Interface
     (Parameters : in out Rose.Invocation.Invocation_Record)
   is
      use type Rose.Capabilities.Capability;
      Cap        : Rose.Capabilities.Capability;
      Identifier : constant Rose.Objects.Capability_Identifier :=
        Parameters.Identifier;
      First      : Natural := 0;
      Page       : Natural := Rose.Invocation.Max_Capabilities;
   begin
      if Rose.Invocation.Sent_Word_Count (Parameters) >= 2 then
         First := Natural (Parameters.Data (1));
      end if;
      if Rose.Invocation.Sent_Word_Count (Parameters) >= 3 then
         Page := Natural'Min (Page, Natural (Parameters.Data (2)));
      end if;
      Rose.System_Calls.Initialize_Reply (Parameters, Parameters.Reply_Cap);
      if Local_Owns /= null and then not Local_Owns (Identifier) then
         Rose.System_Calls.Send_Error
           (Parameters,
            Rose.Invocation.Invalid_Object);
      else
         if First >= 2 then
            Rose.System_Calls.Send_Error
              (Parameters,
               Rose.Invocation.Invalid_Operation);
         else
            if 0 in First .. (First + Page - 1) then
               if Is_On_Cap = Rose.Capabilities.Null_Capability then
                  if not Rose.Server.Has_Instance
                    (Server_Instance,
                     Is_On_Endpoint,
                     Identifier)
                  then
                     Rose.Server.Set_Instance_Cap
                       (Server_Instance,
                        Is_On_Endpoint,
                        Identifier,
                        Rose.Server.Create_Endpoint
                          (Is_On_Endpoint,
                           Identifier));
                  end if;
                  Cap :=
                    Rose.Server.Get_Instance_Cap
                      (Server_Instance,
                       Is_On_Endpoint,
                       Identifier);
               else
                  Cap := Is_On_Cap;
               end if;
               Rose.System_Calls.Send_Cap (Parameters, Cap);
            end if;
            if 1 in First .. (First + Page - 1) then
               if Switch_Cap = Rose.Capabilities.Null_Capability then
                  if not Rose.Server.Has_Instance
                    (Server_Instance,
                     Switch_Endpoint,
                     Identifier)
                  then
                     Rose.Server.Set_Instance_Cap
                       (Server_Instance,
                        Switch_Endpoint,
                        Identifier,
                        Rose.Server.Create_Endpoint
                          (Switch_Endpoint,
                           Identifier));
                  end if;
                  Cap :=
                    Rose.Server.Get_Instance_Cap
                      (Server_Instance,
                       Switch_Endpoint,
                       Identifier);
               else
                  Cap := Switch_Cap;
               end if;
               Rose.System_Calls.Send_Cap (Parameters, Cap);
            end if;
         end if;
      end if;
   end Handle_Get_Toggle_Interface;

   ------------------
   -- Handle_Is_On --
   ------------------

   procedure Handle_Is_On
     (Parameters : in out Rose.Invocation.Invocation_Record)
   is
      Result : constant Boolean := Local_Is_On (Parameters.Identifier);
   begin
      Rose.System_Calls.Initialize_Reply (Parameters, Parameters.Reply_Cap);
      Rose.System_Calls.Send_Word (Parameters, Natural (Boolean'Pos (Result)));
   end Handle_Is_On;

   -------------------
   -- Handle_Switch --
   -------------------

   procedure Handle_Switch
     (Parameters : in out Rose.Invocation.Invocation_Record)
   is
      On : constant Boolean :=
        Rose.System_Calls.Get_Word_32 (Parameters, 0) /= 0;
   begin
      Local_Switch (Parameters.Identifier, On);
      Rose.System_Calls.Initialize_Reply (Parameters, Parameters.Reply_Cap);
   end Handle_Switch;

   -----------------------
   -- Publish_Interface --
   -----------------------

   procedure Publish_Interface
     (Server_Context : in out Rose.Server.Server_Context;
      Is_On          : Is_On_Handler;
      Switch         : Switch_Handler)
   is
   begin
      Local_Is_On := Is_On;
      Local_Switch := Switch;
      Is_On_Cap := Rose.Server.Create_Endpoint (Is_On_Endpoint);
      Switch_Cap := Rose.Server.Create_Endpoint (Switch_Endpoint);
      Published_Cap := Rose.Server.Create_Endpoint (Toggle_Interface);
      Rose.Server.Register_Handler
        (Server_Context,
         Toggle_Interface,
         Handle_Get_Toggle_Interface'Access,
         Owns_Identifier'Access);
      Rose.Server.Register_Handler
        (Server_Context,
         Is_On_Endpoint,
         Handle_Is_On'Access,
         Owns_Identifier'Access);
      Rose.Server.Register_Handler
        (Server_Context,
         Switch_Endpoint,
         Handle_Switch'Access,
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

end Rose.Interfaces.Toggle.Server;
