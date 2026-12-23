with Rose.Invocation;
with Rose.System_Calls;

package body Rose.Interfaces.Cap_Set.Server is

   Server_Instance : Rose.Server.Server_Instance;

   Local_Append    : Append_Handler;

   Append_Cap      : Rose.Capabilities.Capability :=
     Rose.Capabilities.Null_Capability;

   Local_Get_Cap   : Get_Cap_Handler;

   Get_Cap_Cap     : Rose.Capabilities.Capability :=
     Rose.Capabilities.Null_Capability;

   Local_Length    : Length_Handler;

   Length_Cap      : Rose.Capabilities.Capability :=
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

   procedure Handle_Get_Cap_Set_Interface
     (Parameters : in out Rose.Invocation.Invocation_Record);

   procedure Handle_Append
     (Parameters : in out Rose.Invocation.Invocation_Record);

   procedure Handle_Get_Cap
     (Parameters : in out Rose.Invocation.Invocation_Record);

   procedure Handle_Length
     (Parameters : in out Rose.Invocation.Invocation_Record);

   ----------------------
   -- Attach_Interface --
   ----------------------

   procedure Attach_Interface
     (Server_Context : in out Rose.Server.Server_Context;
      Append         : Append_Handler;
      Get_Cap        : Get_Cap_Handler;
      Length         : Length_Handler;
      Instanced      : Boolean := False)
   is
   begin
      Local_Append := Append;
      Local_Get_Cap := Get_Cap;
      Local_Length := Length;
      Rose.Server.Register_Handler
        (Server_Context,
         Cap_Set_Interface,
         Handle_Get_Cap_Set_Interface'Access,
         Owns_Identifier'Access);
      if not Instanced then
         Append_Cap := Rose.Server.Create_Endpoint (Append_Endpoint);
         Get_Cap_Cap := Rose.Server.Create_Endpoint (Get_Cap_Endpoint);
         Length_Cap := Rose.Server.Create_Endpoint (Length_Endpoint);
         Rose.Server.Create_Anonymous_Endpoint (Cap_Set_Interface);
      end if;
      Rose.Server.Register_Handler
        (Server_Context,
         Append_Endpoint,
         Handle_Append'Access,
         Owns_Identifier'Access);
      Rose.Server.Register_Handler
        (Server_Context,
         Get_Cap_Endpoint,
         Handle_Get_Cap'Access,
         Owns_Identifier'Access);
      Rose.Server.Register_Handler
        (Server_Context,
         Length_Endpoint,
         Handle_Length'Access,
         Owns_Identifier'Access);
      Rose.Server.Declare_Members
        (Cap_Set_Interface,
         (Append_Endpoint,
          Get_Cap_Endpoint,
          Length_Endpoint));
   end Attach_Interface;

   -------------------
   -- Create_Server --
   -------------------

   procedure Create_Server
     (Server_Context : in out Rose.Server.Server_Context;
      Append         : Append_Handler;
      Get_Cap        : Get_Cap_Handler;
      Length         : Length_Handler;
      Instanced      : Boolean := False)
   is
   begin
      Attach_Interface (Server_Context, Append, Get_Cap, Length, Instanced);
   end Create_Server;

   --------------------
   -- Get_Append_Cap --
   --------------------

   function Get_Append_Cap return Rose.Capabilities.Capability is (Append_Cap);

   ---------------------
   -- Get_Get_Cap_Cap --
   ---------------------

   function Get_Get_Cap_Cap
      return Rose.Capabilities.Capability
   is (Get_Cap_Cap);

   --------------------
   -- Get_Length_Cap --
   --------------------

   function Get_Length_Cap return Rose.Capabilities.Capability is (Length_Cap);

   -------------------
   -- Handle_Append --
   -------------------

   procedure Handle_Append
     (Parameters : in out Rose.Invocation.Invocation_Record)
   is
      Cap : constant Rose.Capabilities.Capability :=
        Rose.Invocation.Sent_Cap (Parameters, 0);
   begin
      Local_Append (Parameters.Identifier, Cap);
      Rose.System_Calls.Initialize_Reply (Parameters, Parameters.Reply_Cap);
   end Handle_Append;

   --------------------
   -- Handle_Get_Cap --
   --------------------

   procedure Handle_Get_Cap
     (Parameters : in out Rose.Invocation.Invocation_Record)
   is
      Index  : constant Positive :=
        Positive (Rose.System_Calls.Get_Word (Parameters, 0));
      Result : constant Rose.Capabilities.Capability :=
        Local_Get_Cap (Parameters.Identifier, Index);
   begin
      Rose.System_Calls.Initialize_Reply (Parameters, Parameters.Reply_Cap);
      Rose.System_Calls.Send_Cap (Parameters, Result);
   end Handle_Get_Cap;

   ----------------------------------
   -- Handle_Get_Cap_Set_Interface --
   ----------------------------------

   procedure Handle_Get_Cap_Set_Interface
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
         if First >= 3 then
            Rose.System_Calls.Send_Error
              (Parameters,
               Rose.Invocation.Invalid_Operation);
         else
            if 0 in First .. (First + Page - 1) then
               if Append_Cap = Rose.Capabilities.Null_Capability then
                  if not Rose.Server.Has_Instance
                    (Server_Instance,
                     Append_Endpoint,
                     Identifier)
                  then
                     Rose.Server.Set_Instance_Cap
                       (Server_Instance,
                        Append_Endpoint,
                        Identifier,
                        Rose.Server.Create_Endpoint
                          (Append_Endpoint,
                           Identifier));
                  end if;
                  Cap :=
                    Rose.Server.Get_Instance_Cap
                      (Server_Instance,
                       Append_Endpoint,
                       Identifier);
               else
                  Cap := Append_Cap;
               end if;
               Rose.System_Calls.Send_Cap (Parameters, Cap);
            end if;
            if 1 in First .. (First + Page - 1) then
               if Get_Cap_Cap = Rose.Capabilities.Null_Capability then
                  if not Rose.Server.Has_Instance
                    (Server_Instance,
                     Get_Cap_Endpoint,
                     Identifier)
                  then
                     Rose.Server.Set_Instance_Cap
                       (Server_Instance,
                        Get_Cap_Endpoint,
                        Identifier,
                        Rose.Server.Create_Endpoint
                          (Get_Cap_Endpoint,
                           Identifier));
                  end if;
                  Cap :=
                    Rose.Server.Get_Instance_Cap
                      (Server_Instance,
                       Get_Cap_Endpoint,
                       Identifier);
               else
                  Cap := Get_Cap_Cap;
               end if;
               Rose.System_Calls.Send_Cap (Parameters, Cap);
            end if;
            if 2 in First .. (First + Page - 1) then
               if Length_Cap = Rose.Capabilities.Null_Capability then
                  if not Rose.Server.Has_Instance
                    (Server_Instance,
                     Length_Endpoint,
                     Identifier)
                  then
                     Rose.Server.Set_Instance_Cap
                       (Server_Instance,
                        Length_Endpoint,
                        Identifier,
                        Rose.Server.Create_Endpoint
                          (Length_Endpoint,
                           Identifier));
                  end if;
                  Cap :=
                    Rose.Server.Get_Instance_Cap
                      (Server_Instance,
                       Length_Endpoint,
                       Identifier);
               else
                  Cap := Length_Cap;
               end if;
               Rose.System_Calls.Send_Cap (Parameters, Cap);
            end if;
         end if;
      end if;
   end Handle_Get_Cap_Set_Interface;

   -------------------
   -- Handle_Length --
   -------------------

   procedure Handle_Length
     (Parameters : in out Rose.Invocation.Invocation_Record)
   is
      Result : constant Natural := Local_Length (Parameters.Identifier);
   begin
      Rose.System_Calls.Initialize_Reply (Parameters, Parameters.Reply_Cap);
      Rose.System_Calls.Send_Word (Parameters, Result);
   end Handle_Length;

   -----------------------
   -- Publish_Interface --
   -----------------------

   procedure Publish_Interface
     (Server_Context : in out Rose.Server.Server_Context;
      Append         : Append_Handler;
      Get_Cap        : Get_Cap_Handler;
      Length         : Length_Handler)
   is
   begin
      Local_Append := Append;
      Local_Get_Cap := Get_Cap;
      Local_Length := Length;
      Append_Cap := Rose.Server.Create_Endpoint (Append_Endpoint);
      Get_Cap_Cap := Rose.Server.Create_Endpoint (Get_Cap_Endpoint);
      Length_Cap := Rose.Server.Create_Endpoint (Length_Endpoint);
      Published_Cap := Rose.Server.Create_Endpoint (Cap_Set_Interface);
      Rose.Server.Register_Handler
        (Server_Context,
         Cap_Set_Interface,
         Handle_Get_Cap_Set_Interface'Access,
         Owns_Identifier'Access);
      Rose.Server.Register_Handler
        (Server_Context,
         Append_Endpoint,
         Handle_Append'Access,
         Owns_Identifier'Access);
      Rose.Server.Register_Handler
        (Server_Context,
         Get_Cap_Endpoint,
         Handle_Get_Cap'Access,
         Owns_Identifier'Access);
      Rose.Server.Register_Handler
        (Server_Context,
         Length_Endpoint,
         Handle_Length'Access,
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

end Rose.Interfaces.Cap_Set.Server;
