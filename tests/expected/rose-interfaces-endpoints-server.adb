with Rose.Invocation;
with Rose.System_Calls;

package body Rose.Interfaces.Endpoints.Server is

   Server_Instance : Rose.Server.Server_Instance;

   Local_Find      : Find_Handler;

   Find_Cap        : Rose.Capabilities.Capability :=
     Rose.Capabilities.Null_Capability;

   Local_Forget    : Forget_Handler;

   Forget_Cap      : Rose.Capabilities.Capability :=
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

   procedure Handle_Get_Endpoints_Interface
     (Parameters : in out Rose.Invocation.Invocation_Record);

   procedure Handle_Find
     (Parameters : in out Rose.Invocation.Invocation_Record);

   procedure Handle_Forget
     (Parameters : in out Rose.Invocation.Invocation_Record);

   ----------------------
   -- Attach_Interface --
   ----------------------

   procedure Attach_Interface
     (Server_Context : in out Rose.Server.Server_Context;
      Find           : Find_Handler;
      Forget         : Forget_Handler;
      Instanced      : Boolean := False)
   is
   begin
      Local_Find := Find;
      Local_Forget := Forget;
      Rose.Server.Register_Handler
        (Server_Context,
         Endpoints_Interface,
         Handle_Get_Endpoints_Interface'Access,
         Owns_Identifier'Access);
      if not Instanced then
         Find_Cap := Rose.Server.Create_Endpoint (Find_Endpoint);
         Forget_Cap := Rose.Server.Create_Endpoint (Forget_Endpoint);
         Rose.Server.Create_Anonymous_Endpoint (Endpoints_Interface);
      end if;
      Rose.Server.Register_Handler
        (Server_Context,
         Find_Endpoint,
         Handle_Find'Access,
         Owns_Identifier'Access);
      Rose.Server.Register_Handler
        (Server_Context,
         Forget_Endpoint,
         Handle_Forget'Access,
         Owns_Identifier'Access);
      Rose.Server.Declare_Members
        (Endpoints_Interface,
         (Find_Endpoint,
          Forget_Endpoint));
   end Attach_Interface;

   -------------------
   -- Create_Server --
   -------------------

   procedure Create_Server
     (Server_Context : in out Rose.Server.Server_Context;
      Find           : Find_Handler;
      Forget         : Forget_Handler;
      Instanced      : Boolean := False)
   is
   begin
      Attach_Interface (Server_Context, Find, Forget, Instanced);
   end Create_Server;

   ------------------
   -- Get_Find_Cap --
   ------------------

   function Get_Find_Cap return Rose.Capabilities.Capability is (Find_Cap);

   --------------------
   -- Get_Forget_Cap --
   --------------------

   function Get_Forget_Cap return Rose.Capabilities.Capability is (Forget_Cap);

   -----------------
   -- Handle_Find --
   -----------------

   procedure Handle_Find
     (Parameters : in out Rose.Invocation.Invocation_Record)
   is
      Kind   : constant Rose.Objects.Endpoint_Id :=
        Rose.Objects.Endpoint_Id
          (Rose.System_Calls.Get_Word_64 (Parameters, 0));
      Result : constant Natural := Local_Find (Parameters.Identifier, Kind);
   begin
      Rose.System_Calls.Initialize_Reply (Parameters, Parameters.Reply_Cap);
      Rose.System_Calls.Send_Word (Parameters, Result);
   end Handle_Find;

   -------------------
   -- Handle_Forget --
   -------------------

   procedure Handle_Forget
     (Parameters : in out Rose.Invocation.Invocation_Record)
   is
      Kind : constant Rose.Objects.Endpoint_Id :=
        Rose.Objects.Endpoint_Id
          (Rose.System_Calls.Get_Word_64 (Parameters, 0));
   begin
      Local_Forget (Parameters.Identifier, Kind);
      Rose.System_Calls.Initialize_Reply (Parameters, Parameters.Reply_Cap);
   end Handle_Forget;

   ------------------------------------
   -- Handle_Get_Endpoints_Interface --
   ------------------------------------

   procedure Handle_Get_Endpoints_Interface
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
               if Find_Cap = Rose.Capabilities.Null_Capability then
                  if not Rose.Server.Has_Instance
                    (Server_Instance,
                     Find_Endpoint,
                     Identifier)
                  then
                     Rose.Server.Set_Instance_Cap
                       (Server_Instance,
                        Find_Endpoint,
                        Identifier,
                        Rose.Server.Create_Endpoint
                          (Find_Endpoint,
                           Identifier));
                  end if;
                  Cap :=
                    Rose.Server.Get_Instance_Cap
                      (Server_Instance,
                       Find_Endpoint,
                       Identifier);
               else
                  Cap := Find_Cap;
               end if;
               Rose.System_Calls.Send_Cap (Parameters, Cap);
            end if;
            if 1 in First .. (First + Page - 1) then
               if Forget_Cap = Rose.Capabilities.Null_Capability then
                  if not Rose.Server.Has_Instance
                    (Server_Instance,
                     Forget_Endpoint,
                     Identifier)
                  then
                     Rose.Server.Set_Instance_Cap
                       (Server_Instance,
                        Forget_Endpoint,
                        Identifier,
                        Rose.Server.Create_Endpoint
                          (Forget_Endpoint,
                           Identifier));
                  end if;
                  Cap :=
                    Rose.Server.Get_Instance_Cap
                      (Server_Instance,
                       Forget_Endpoint,
                       Identifier);
               else
                  Cap := Forget_Cap;
               end if;
               Rose.System_Calls.Send_Cap (Parameters, Cap);
            end if;
         end if;
      end if;
   end Handle_Get_Endpoints_Interface;

   -----------------------
   -- Publish_Interface --
   -----------------------

   procedure Publish_Interface
     (Server_Context : in out Rose.Server.Server_Context;
      Find           : Find_Handler;
      Forget         : Forget_Handler)
   is
   begin
      Local_Find := Find;
      Local_Forget := Forget;
      Find_Cap := Rose.Server.Create_Endpoint (Find_Endpoint);
      Forget_Cap := Rose.Server.Create_Endpoint (Forget_Endpoint);
      Published_Cap := Rose.Server.Create_Endpoint (Endpoints_Interface);
      Rose.Server.Register_Handler
        (Server_Context,
         Endpoints_Interface,
         Handle_Get_Endpoints_Interface'Access,
         Owns_Identifier'Access);
      Rose.Server.Register_Handler
        (Server_Context,
         Find_Endpoint,
         Handle_Find'Access,
         Owns_Identifier'Access);
      Rose.Server.Register_Handler
        (Server_Context,
         Forget_Endpoint,
         Handle_Forget'Access,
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

end Rose.Interfaces.Endpoints.Server;
