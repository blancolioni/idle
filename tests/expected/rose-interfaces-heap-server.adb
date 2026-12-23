with Rose.Invocation;
with Rose.System_Calls;

package body Rose.Interfaces.Heap.Server is

   Server_Instance         : Rose.Server.Server_Instance;

   Local_Current_Bound     : Current_Bound_Handler;

   Current_Bound_Cap       : Rose.Capabilities.Capability :=
     Rose.Capabilities.Null_Capability;

   Local_Request_New_Bound : Request_New_Bound_Handler;

   Request_New_Bound_Cap   : Rose.Capabilities.Capability :=
     Rose.Capabilities.Null_Capability;

   Published_Cap           : Rose.Capabilities.Capability :=
     Rose.Capabilities.Null_Capability;

   Local_Owns              : Owns_Function := null;

   ---------------------
   -- Owns_Identifier --
   ---------------------

   function Owns_Identifier
     (Identifier : Rose.Objects.Capability_Identifier)
      return Boolean
   is (Local_Owns = null or else Local_Owns (Identifier));

   procedure Handle_Get_Heap_Interface
     (Parameters : in out Rose.Invocation.Invocation_Record);

   procedure Handle_Current_Bound
     (Parameters : in out Rose.Invocation.Invocation_Record);

   procedure Handle_Request_New_Bound
     (Parameters : in out Rose.Invocation.Invocation_Record);

   ----------------------
   -- Attach_Interface --
   ----------------------

   procedure Attach_Interface
     (Server_Context    : in out Rose.Server.Server_Context;
      Current_Bound     : Current_Bound_Handler;
      Request_New_Bound : Request_New_Bound_Handler;
      Instanced         : Boolean := False)
   is
   begin
      Local_Current_Bound := Current_Bound;
      Local_Request_New_Bound := Request_New_Bound;
      Rose.Server.Register_Handler
        (Server_Context,
         Heap_Interface,
         Handle_Get_Heap_Interface'Access,
         Owns_Identifier'Access);
      if not Instanced then
         Current_Bound_Cap :=
           Rose.Server.Create_Endpoint (Current_Bound_Endpoint);
         Request_New_Bound_Cap :=
           Rose.Server.Create_Endpoint (Request_New_Bound_Endpoint);
         Rose.Server.Create_Anonymous_Endpoint (Heap_Interface);
      end if;
      Rose.Server.Register_Handler
        (Server_Context,
         Current_Bound_Endpoint,
         Handle_Current_Bound'Access,
         Owns_Identifier'Access);
      Rose.Server.Register_Handler
        (Server_Context,
         Request_New_Bound_Endpoint,
         Handle_Request_New_Bound'Access,
         Owns_Identifier'Access);
      Rose.Server.Declare_Members
        (Heap_Interface,
         (Current_Bound_Endpoint,
          Request_New_Bound_Endpoint));
   end Attach_Interface;

   -------------------
   -- Create_Server --
   -------------------

   procedure Create_Server
     (Server_Context    : in out Rose.Server.Server_Context;
      Current_Bound     : Current_Bound_Handler;
      Request_New_Bound : Request_New_Bound_Handler;
      Instanced         : Boolean := False)
   is
   begin
      Attach_Interface
        (Server_Context,
         Current_Bound,
         Request_New_Bound,
         Instanced);
   end Create_Server;

   ---------------------------
   -- Get_Current_Bound_Cap --
   ---------------------------

   function Get_Current_Bound_Cap
      return Rose.Capabilities.Capability
   is (Current_Bound_Cap);

   -------------------------------
   -- Get_Request_New_Bound_Cap --
   -------------------------------

   function Get_Request_New_Bound_Cap
      return Rose.Capabilities.Capability
   is (Request_New_Bound_Cap);

   --------------------------
   -- Handle_Current_Bound --
   --------------------------

   procedure Handle_Current_Bound
     (Parameters : in out Rose.Invocation.Invocation_Record)
   is
      Result : constant Rose.Words.Word :=
        Local_Current_Bound (Parameters.Identifier);
   begin
      Rose.System_Calls.Initialize_Reply (Parameters, Parameters.Reply_Cap);
      Rose.System_Calls.Send_Word (Parameters, Result);
   end Handle_Current_Bound;

   -------------------------------
   -- Handle_Get_Heap_Interface --
   -------------------------------

   procedure Handle_Get_Heap_Interface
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
               if Current_Bound_Cap = Rose.Capabilities.Null_Capability then
                  if not Rose.Server.Has_Instance
                    (Server_Instance,
                     Current_Bound_Endpoint,
                     Identifier)
                  then
                     Rose.Server.Set_Instance_Cap
                       (Server_Instance,
                        Current_Bound_Endpoint,
                        Identifier,
                        Rose.Server.Create_Endpoint
                          (Current_Bound_Endpoint,
                           Identifier));
                  end if;
                  Cap :=
                    Rose.Server.Get_Instance_Cap
                      (Server_Instance,
                       Current_Bound_Endpoint,
                       Identifier);
               else
                  Cap := Current_Bound_Cap;
               end if;
               Rose.System_Calls.Send_Cap (Parameters, Cap);
            end if;
            if 1 in First .. (First + Page - 1) then
               if Request_New_Bound_Cap = Rose.Capabilities.Null_Capability
               then
                  if not Rose.Server.Has_Instance
                    (Server_Instance,
                     Request_New_Bound_Endpoint,
                     Identifier)
                  then
                     Rose.Server.Set_Instance_Cap
                       (Server_Instance,
                        Request_New_Bound_Endpoint,
                        Identifier,
                        Rose.Server.Create_Endpoint
                          (Request_New_Bound_Endpoint,
                           Identifier));
                  end if;
                  Cap :=
                    Rose.Server.Get_Instance_Cap
                      (Server_Instance,
                       Request_New_Bound_Endpoint,
                       Identifier);
               else
                  Cap := Request_New_Bound_Cap;
               end if;
               Rose.System_Calls.Send_Cap (Parameters, Cap);
            end if;
         end if;
      end if;
   end Handle_Get_Heap_Interface;

   ------------------------------
   -- Handle_Request_New_Bound --
   ------------------------------

   procedure Handle_Request_New_Bound
     (Parameters : in out Rose.Invocation.Invocation_Record)
   is
      New_Bound : constant Rose.Words.Word :=
        Rose.System_Calls.Get_Word (Parameters, 0);
   begin
      Local_Request_New_Bound (Parameters.Identifier, New_Bound);
      Rose.System_Calls.Initialize_Reply (Parameters, Parameters.Reply_Cap);
   end Handle_Request_New_Bound;

   -----------------------
   -- Publish_Interface --
   -----------------------

   procedure Publish_Interface
     (Server_Context    : in out Rose.Server.Server_Context;
      Current_Bound     : Current_Bound_Handler;
      Request_New_Bound : Request_New_Bound_Handler)
   is
   begin
      Local_Current_Bound := Current_Bound;
      Local_Request_New_Bound := Request_New_Bound;
      Current_Bound_Cap :=
        Rose.Server.Create_Endpoint (Current_Bound_Endpoint);
      Request_New_Bound_Cap :=
        Rose.Server.Create_Endpoint (Request_New_Bound_Endpoint);
      Published_Cap := Rose.Server.Create_Endpoint (Heap_Interface);
      Rose.Server.Register_Handler
        (Server_Context,
         Heap_Interface,
         Handle_Get_Heap_Interface'Access,
         Owns_Identifier'Access);
      Rose.Server.Register_Handler
        (Server_Context,
         Current_Bound_Endpoint,
         Handle_Current_Bound'Access,
         Owns_Identifier'Access);
      Rose.Server.Register_Handler
        (Server_Context,
         Request_New_Bound_Endpoint,
         Handle_Request_New_Bound'Access,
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

end Rose.Interfaces.Heap.Server;
