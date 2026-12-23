with Rose.Invocation;
with Rose.System_Calls;

package body Rose.Interfaces.Timer.Server is

   Server_Instance : Rose.Server.Server_Instance;

   Local_Set_Timer : Set_Timer_Handler;

   Set_Timer_Cap   : Rose.Capabilities.Capability :=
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

   procedure Handle_Get_Timer_Interface
     (Parameters : in out Rose.Invocation.Invocation_Record);

   procedure Handle_Set_Timer
     (Parameters : in out Rose.Invocation.Invocation_Record);

   ----------------------
   -- Attach_Interface --
   ----------------------

   procedure Attach_Interface
     (Server_Context : in out Rose.Server.Server_Context;
      Set_Timer      : Set_Timer_Handler;
      Instanced      : Boolean := False)
   is
   begin
      Local_Set_Timer := Set_Timer;
      Rose.Server.Register_Handler
        (Server_Context,
         Timer_Interface,
         Handle_Get_Timer_Interface'Access,
         Owns_Identifier'Access);
      if not Instanced then
         Set_Timer_Cap := Rose.Server.Create_Endpoint (Set_Timer_Endpoint);
         Rose.Server.Create_Anonymous_Endpoint (Timer_Interface);
      end if;
      Rose.Server.Register_Handler
        (Server_Context,
         Set_Timer_Endpoint,
         Handle_Set_Timer'Access,
         Owns_Identifier'Access);
      Rose.Server.Declare_Members (Timer_Interface, (1 => Set_Timer_Endpoint));
   end Attach_Interface;

   -------------------
   -- Create_Server --
   -------------------

   procedure Create_Server
     (Server_Context : in out Rose.Server.Server_Context;
      Set_Timer      : Set_Timer_Handler;
      Instanced      : Boolean := False)
   is
   begin
      Attach_Interface (Server_Context, Set_Timer, Instanced);
   end Create_Server;

   -----------------------
   -- Get_Set_Timer_Cap --
   -----------------------

   function Get_Set_Timer_Cap
      return Rose.Capabilities.Capability
   is (Set_Timer_Cap);

   --------------------------------
   -- Handle_Get_Timer_Interface --
   --------------------------------

   procedure Handle_Get_Timer_Interface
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
         if First >= 1 then
            Rose.System_Calls.Send_Error
              (Parameters,
               Rose.Invocation.Invalid_Operation);
         else
            if 0 in First .. (First + Page - 1) then
               if Set_Timer_Cap = Rose.Capabilities.Null_Capability then
                  if not Rose.Server.Has_Instance
                    (Server_Instance,
                     Set_Timer_Endpoint,
                     Identifier)
                  then
                     Rose.Server.Set_Instance_Cap
                       (Server_Instance,
                        Set_Timer_Endpoint,
                        Identifier,
                        Rose.Server.Create_Endpoint
                          (Set_Timer_Endpoint,
                           Identifier));
                  end if;
                  Cap :=
                    Rose.Server.Get_Instance_Cap
                      (Server_Instance,
                       Set_Timer_Endpoint,
                       Identifier);
               else
                  Cap := Set_Timer_Cap;
               end if;
               Rose.System_Calls.Send_Cap (Parameters, Cap);
            end if;
         end if;
      end if;
   end Handle_Get_Timer_Interface;

   ----------------------
   -- Handle_Set_Timer --
   ----------------------

   procedure Handle_Set_Timer
     (Parameters : in out Rose.Invocation.Invocation_Record)
   is
      Milliseconds : constant Rose.Words.Word :=
        Rose.System_Calls.Get_Word (Parameters, 0);
      Cap          : constant Rose.Capabilities.Capability :=
        Rose.Invocation.Sent_Cap (Parameters, 0);
      Result       : constant Rose.Capabilities.Capability :=
        Local_Set_Timer (Parameters.Identifier, Milliseconds, Cap);
   begin
      Rose.System_Calls.Initialize_Reply (Parameters, Parameters.Reply_Cap);
      Rose.System_Calls.Send_Cap (Parameters, Result);
   end Handle_Set_Timer;

   -----------------------
   -- Publish_Interface --
   -----------------------

   procedure Publish_Interface
     (Server_Context : in out Rose.Server.Server_Context;
      Set_Timer      : Set_Timer_Handler)
   is
   begin
      Local_Set_Timer := Set_Timer;
      Set_Timer_Cap := Rose.Server.Create_Endpoint (Set_Timer_Endpoint);
      Published_Cap := Rose.Server.Create_Endpoint (Timer_Interface);
      Rose.Server.Register_Handler
        (Server_Context,
         Timer_Interface,
         Handle_Get_Timer_Interface'Access,
         Owns_Identifier'Access);
      Rose.Server.Register_Handler
        (Server_Context,
         Set_Timer_Endpoint,
         Handle_Set_Timer'Access,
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

end Rose.Interfaces.Timer.Server;
