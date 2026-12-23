with Rose.Invocation;
with Rose.System_Calls;

package body Rose.Interfaces.Process.Server is

   Server_Instance                 : Rose.Server.Server_Instance;

   Local_Add_Segment               : Add_Segment_Handler;

   Add_Segment_Cap                 : Rose.Capabilities.Capability :=
     Rose.Capabilities.Null_Capability;

   Local_Add_Nonpersistent_Segment : Add_Nonpersistent_Segment_Handler;

   Add_Nonpersistent_Segment_Cap   : Rose.Capabilities.Capability :=
     Rose.Capabilities.Null_Capability;

   Local_Published_Interface       : Published_Interface_Handler;

   Published_Interface_Cap         : Rose.Capabilities.Capability :=
     Rose.Capabilities.Null_Capability;

   Local_Destroy                   : Destroy_Handler;

   Destroy_Cap                     : Rose.Capabilities.Capability :=
     Rose.Capabilities.Null_Capability;

   Local_Get_Object_Id             : Get_Object_Id_Handler;

   Get_Object_Id_Cap               : Rose.Capabilities.Capability :=
     Rose.Capabilities.Null_Capability;

   Local_Heap_Interface            : Heap_Interface_Handler;

   Heap_Interface_Cap              : Rose.Capabilities.Capability :=
     Rose.Capabilities.Null_Capability;

   Local_Exit_Process              : Exit_Process_Handler;

   Exit_Process_Cap                : Rose.Capabilities.Capability :=
     Rose.Capabilities.Null_Capability;

   Local_Publish_Interface         : Publish_Interface_Handler;

   Publish_Interface_Cap           : Rose.Capabilities.Capability :=
     Rose.Capabilities.Null_Capability;

   Published_Cap                   : Rose.Capabilities.Capability :=
     Rose.Capabilities.Null_Capability;

   Local_Owns                      : Owns_Function := null;

   ---------------------
   -- Owns_Identifier --
   ---------------------

   function Owns_Identifier
     (Identifier : Rose.Objects.Capability_Identifier)
      return Boolean
   is (Local_Owns = null or else Local_Owns (Identifier));

   procedure Handle_Get_Segment_Interface
     (Parameters : in out Rose.Invocation.Invocation_Record);

   procedure Handle_Get_Server_Interface
     (Parameters : in out Rose.Invocation.Invocation_Record);

   procedure Handle_Get_Cap_Interface
     (Parameters : in out Rose.Invocation.Invocation_Record);

   procedure Handle_Get_Process_Interface
     (Parameters : in out Rose.Invocation.Invocation_Record);

   procedure Handle_Add_Segment
     (Parameters : in out Rose.Invocation.Invocation_Record);

   procedure Handle_Add_Nonpersistent_Segment
     (Parameters : in out Rose.Invocation.Invocation_Record);

   procedure Handle_Published_Interface
     (Parameters : in out Rose.Invocation.Invocation_Record);

   procedure Handle_Destroy
     (Parameters : in out Rose.Invocation.Invocation_Record);

   procedure Handle_Get_Object_Id
     (Parameters : in out Rose.Invocation.Invocation_Record);

   procedure Handle_Heap_Interface
     (Parameters : in out Rose.Invocation.Invocation_Record);

   procedure Handle_Exit_Process
     (Parameters : in out Rose.Invocation.Invocation_Record);

   procedure Handle_Publish_Interface
     (Parameters : in out Rose.Invocation.Invocation_Record);

   ----------------------
   -- Attach_Interface --
   ----------------------

   procedure Attach_Interface
     (Server_Context            : in out Rose.Server.Server_Context;
      Add_Segment               : Add_Segment_Handler;
      Add_Nonpersistent_Segment : Add_Nonpersistent_Segment_Handler;
      Published_Interface       : Published_Interface_Handler;
      Destroy                   : Destroy_Handler;
      Get_Object_Id             : Get_Object_Id_Handler;
      Heap_Interface            : Heap_Interface_Handler;
      Exit_Process              : Exit_Process_Handler;
      Publish_Interface         : Publish_Interface_Handler;
      Instanced                 : Boolean := False)
   is
   begin
      Local_Add_Segment := Add_Segment;
      Local_Add_Nonpersistent_Segment := Add_Nonpersistent_Segment;
      Local_Published_Interface := Published_Interface;
      Local_Destroy := Destroy;
      Local_Get_Object_Id := Get_Object_Id;
      Local_Heap_Interface := Heap_Interface;
      Local_Exit_Process := Exit_Process;
      Local_Publish_Interface := Publish_Interface;
      Rose.Server.Register_Handler
        (Server_Context,
         Segment_Interface,
         Handle_Get_Segment_Interface'Access,
         Owns_Identifier'Access);
      Rose.Server.Register_Handler
        (Server_Context,
         Server_Interface,
         Handle_Get_Server_Interface'Access,
         Owns_Identifier'Access);
      Rose.Server.Register_Handler
        (Server_Context,
         Cap_Interface,
         Handle_Get_Cap_Interface'Access,
         Owns_Identifier'Access);
      Rose.Server.Register_Handler
        (Server_Context,
         Process_Interface,
         Handle_Get_Process_Interface'Access,
         Owns_Identifier'Access);
      if not Instanced then
         Add_Segment_Cap := Rose.Server.Create_Endpoint (Add_Segment_Endpoint);
         Add_Nonpersistent_Segment_Cap :=
           Rose.Server.Create_Endpoint (Add_Nonpersistent_Segment_Endpoint);
         Published_Interface_Cap :=
           Rose.Server.Create_Endpoint (Published_Interface_Endpoint);
         Destroy_Cap := Rose.Server.Create_Endpoint (Destroy_Endpoint);
         Get_Object_Id_Cap :=
           Rose.Server.Create_Endpoint (Get_Object_Id_Endpoint);
         Heap_Interface_Cap :=
           Rose.Server.Create_Endpoint (Heap_Interface_Endpoint);
         Exit_Process_Cap :=
           Rose.Server.Create_Endpoint (Exit_Process_Endpoint);
         Publish_Interface_Cap :=
           Rose.Server.Create_Endpoint (Publish_Interface_Endpoint);
         Rose.Server.Create_Anonymous_Endpoint (Segment_Interface);
         Rose.Server.Create_Anonymous_Endpoint (Server_Interface);
         Rose.Server.Create_Anonymous_Endpoint (Cap_Interface);
         Rose.Server.Create_Anonymous_Endpoint (Process_Interface);
      end if;
      Rose.Server.Register_Handler
        (Server_Context,
         Add_Segment_Endpoint,
         Handle_Add_Segment'Access,
         Owns_Identifier'Access);
      Rose.Server.Register_Handler
        (Server_Context,
         Add_Nonpersistent_Segment_Endpoint,
         Handle_Add_Nonpersistent_Segment'Access,
         Owns_Identifier'Access);
      Rose.Server.Register_Handler
        (Server_Context,
         Published_Interface_Endpoint,
         Handle_Published_Interface'Access,
         Owns_Identifier'Access);
      Rose.Server.Register_Handler
        (Server_Context,
         Destroy_Endpoint,
         Handle_Destroy'Access,
         Owns_Identifier'Access);
      Rose.Server.Register_Handler
        (Server_Context,
         Get_Object_Id_Endpoint,
         Handle_Get_Object_Id'Access,
         Owns_Identifier'Access);
      Rose.Server.Register_Handler
        (Server_Context,
         Heap_Interface_Endpoint,
         Handle_Heap_Interface'Access,
         Owns_Identifier'Access);
      Rose.Server.Register_Handler
        (Server_Context,
         Exit_Process_Endpoint,
         Handle_Exit_Process'Access,
         Owns_Identifier'Access);
      Rose.Server.Register_Handler
        (Server_Context,
         Publish_Interface_Endpoint,
         Handle_Publish_Interface'Access,
         Owns_Identifier'Access);
      Rose.Server.Declare_Members
        (Segment_Interface,
         (Add_Segment_Endpoint,
          Add_Nonpersistent_Segment_Endpoint));
      Rose.Server.Declare_Members
        (Server_Interface,
         (1 => Published_Interface_Endpoint));
      Rose.Server.Declare_Members
        (Cap_Interface,
         (Destroy_Endpoint,
          Get_Object_Id_Endpoint));
      Rose.Server.Declare_Members
        (Process_Interface,
         (Add_Segment_Endpoint,
          Add_Nonpersistent_Segment_Endpoint,
          Published_Interface_Endpoint,
          Destroy_Endpoint,
          Get_Object_Id_Endpoint,
          Heap_Interface_Endpoint,
          Exit_Process_Endpoint,
          Publish_Interface_Endpoint));
   end Attach_Interface;

   -------------------
   -- Create_Server --
   -------------------

   procedure Create_Server
     (Server_Context            : in out Rose.Server.Server_Context;
      Add_Segment               : Add_Segment_Handler;
      Add_Nonpersistent_Segment : Add_Nonpersistent_Segment_Handler;
      Published_Interface       : Published_Interface_Handler;
      Destroy                   : Destroy_Handler;
      Get_Object_Id             : Get_Object_Id_Handler;
      Heap_Interface            : Heap_Interface_Handler;
      Exit_Process              : Exit_Process_Handler;
      Publish_Interface         : Publish_Interface_Handler;
      Instanced                 : Boolean := False)
   is
   begin
      Attach_Interface
        (Server_Context,
         Add_Segment,
         Add_Nonpersistent_Segment,
         Published_Interface,
         Destroy,
         Get_Object_Id,
         Heap_Interface,
         Exit_Process,
         Publish_Interface,
         Instanced);
   end Create_Server;

   ---------------------------------------
   -- Get_Add_Nonpersistent_Segment_Cap --
   ---------------------------------------

   function Get_Add_Nonpersistent_Segment_Cap
      return Rose.Capabilities.Capability
   is (Add_Nonpersistent_Segment_Cap);

   -------------------------
   -- Get_Add_Segment_Cap --
   -------------------------

   function Get_Add_Segment_Cap
      return Rose.Capabilities.Capability
   is (Add_Segment_Cap);

   ---------------------
   -- Get_Destroy_Cap --
   ---------------------

   function Get_Destroy_Cap
      return Rose.Capabilities.Capability
   is (Destroy_Cap);

   --------------------------
   -- Get_Exit_Process_Cap --
   --------------------------

   function Get_Exit_Process_Cap
      return Rose.Capabilities.Capability
   is (Exit_Process_Cap);

   ---------------------------
   -- Get_Get_Object_Id_Cap --
   ---------------------------

   function Get_Get_Object_Id_Cap
      return Rose.Capabilities.Capability
   is (Get_Object_Id_Cap);

   ----------------------------
   -- Get_Heap_Interface_Cap --
   ----------------------------

   function Get_Heap_Interface_Cap
      return Rose.Capabilities.Capability
   is (Heap_Interface_Cap);

   -------------------------------
   -- Get_Publish_Interface_Cap --
   -------------------------------

   function Get_Publish_Interface_Cap
      return Rose.Capabilities.Capability
   is (Publish_Interface_Cap);

   ---------------------------------
   -- Get_Published_Interface_Cap --
   ---------------------------------

   function Get_Published_Interface_Cap
      return Rose.Capabilities.Capability
   is (Published_Interface_Cap);

   --------------------------------------
   -- Handle_Add_Nonpersistent_Segment --
   --------------------------------------

   procedure Handle_Add_Nonpersistent_Segment
     (Parameters : in out Rose.Invocation.Invocation_Record)
   is
      Virtual_Base  : constant Rose.Words.Word :=
        Rose.System_Calls.Get_Word (Parameters, 0);
      Virtual_Bound : constant Rose.Words.Word :=
        Rose.System_Calls.Get_Word (Parameters, 1);
      Flags         : constant Rose.Words.Word :=
        Rose.System_Calls.Get_Word (Parameters, 2);
   begin
      Local_Add_Nonpersistent_Segment
        (Parameters.Identifier,
         Virtual_Base,
         Virtual_Bound,
         Flags);
      Rose.System_Calls.Initialize_Reply (Parameters, Parameters.Reply_Cap);
   end Handle_Add_Nonpersistent_Segment;

   ------------------------
   -- Handle_Add_Segment --
   ------------------------

   procedure Handle_Add_Segment
     (Parameters : in out Rose.Invocation.Invocation_Record)
   is
      Virtual_Base  : constant Rose.Words.Word :=
        Rose.System_Calls.Get_Word (Parameters, 0);
      Virtual_Bound : constant Rose.Words.Word :=
        Rose.System_Calls.Get_Word (Parameters, 1);
      Region        : constant Rose.Capabilities.Capability :=
        Rose.Invocation.Sent_Cap (Parameters, 0);
      Region_Offset : constant Rose.Words.Word :=
        Rose.System_Calls.Get_Word (Parameters, 2);
      Flags         : constant Rose.Words.Word :=
        Rose.System_Calls.Get_Word (Parameters, 3);
   begin
      Local_Add_Segment
        (Parameters.Identifier,
         Virtual_Base,
         Virtual_Bound,
         Region,
         Region_Offset,
         Flags);
      Rose.System_Calls.Initialize_Reply (Parameters, Parameters.Reply_Cap);
   end Handle_Add_Segment;

   --------------------
   -- Handle_Destroy --
   --------------------

   procedure Handle_Destroy
     (Parameters : in out Rose.Invocation.Invocation_Record)
   is
   begin
      Local_Destroy (Parameters.Identifier);
      Rose.System_Calls.Initialize_Reply (Parameters, Parameters.Reply_Cap);
   end Handle_Destroy;

   -------------------------
   -- Handle_Exit_Process --
   -------------------------

   procedure Handle_Exit_Process
     (Parameters : in out Rose.Invocation.Invocation_Record)
   is
      Exit_Status : constant Natural :=
        Natural (Rose.System_Calls.Get_Word (Parameters, 0));
   begin
      Local_Exit_Process (Parameters.Identifier, Exit_Status);
      Rose.System_Calls.Initialize_Reply (Parameters, Parameters.Reply_Cap);
   end Handle_Exit_Process;

   ------------------------------
   -- Handle_Get_Cap_Interface --
   ------------------------------

   procedure Handle_Get_Cap_Interface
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
               if Destroy_Cap = Rose.Capabilities.Null_Capability then
                  if not Rose.Server.Has_Instance
                    (Server_Instance,
                     Destroy_Endpoint,
                     Identifier)
                  then
                     Rose.Server.Set_Instance_Cap
                       (Server_Instance,
                        Destroy_Endpoint,
                        Identifier,
                        Rose.Server.Create_Endpoint
                          (Destroy_Endpoint,
                           Identifier));
                  end if;
                  Cap :=
                    Rose.Server.Get_Instance_Cap
                      (Server_Instance,
                       Destroy_Endpoint,
                       Identifier);
               else
                  Cap := Destroy_Cap;
               end if;
               Rose.System_Calls.Send_Cap (Parameters, Cap);
            end if;
            if 1 in First .. (First + Page - 1) then
               if Get_Object_Id_Cap = Rose.Capabilities.Null_Capability then
                  if not Rose.Server.Has_Instance
                    (Server_Instance,
                     Get_Object_Id_Endpoint,
                     Identifier)
                  then
                     Rose.Server.Set_Instance_Cap
                       (Server_Instance,
                        Get_Object_Id_Endpoint,
                        Identifier,
                        Rose.Server.Create_Endpoint
                          (Get_Object_Id_Endpoint,
                           Identifier));
                  end if;
                  Cap :=
                    Rose.Server.Get_Instance_Cap
                      (Server_Instance,
                       Get_Object_Id_Endpoint,
                       Identifier);
               else
                  Cap := Get_Object_Id_Cap;
               end if;
               Rose.System_Calls.Send_Cap (Parameters, Cap);
            end if;
         end if;
      end if;
   end Handle_Get_Cap_Interface;

   --------------------------
   -- Handle_Get_Object_Id --
   --------------------------

   procedure Handle_Get_Object_Id
     (Parameters : in out Rose.Invocation.Invocation_Record)
   is
      Result : constant Rose.Objects.Object_Id :=
        Local_Get_Object_Id (Parameters.Identifier);
   begin
      Rose.System_Calls.Initialize_Reply (Parameters, Parameters.Reply_Cap);
      Rose.System_Calls.Send_Object_Id (Parameters, Result);
   end Handle_Get_Object_Id;

   ----------------------------------
   -- Handle_Get_Process_Interface --
   ----------------------------------

   procedure Handle_Get_Process_Interface
     (Parameters : in out Rose.Invocation.Invocation_Record)
   is
      use type Rose.Capabilities.Capability;
      Cap        : Rose.Capabilities.Capability;
      Identifier : constant Rose.Objects.Capability_Identifier :=
        Parameters.Identifier;
      Ancestor   : Natural := 0;
      First      : Natural := 0;
      Page       : Natural := Rose.Invocation.Max_Capabilities;
   begin
      if Parameters.Control.Flags (Rose.Invocation.Send_Words) then
         Ancestor := Natural (Parameters.Data (0));
      end if;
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
         if Ancestor = 0 then
            if First >= 8 then
               Rose.System_Calls.Send_Error
                 (Parameters,
                  Rose.Invocation.Invalid_Operation);
            else
               if 0 in First .. (First + Page - 1) then
                  if Add_Segment_Cap = Rose.Capabilities.Null_Capability then
                     if not Rose.Server.Has_Instance
                       (Server_Instance,
                        Add_Segment_Endpoint,
                        Identifier)
                     then
                        Rose.Server.Set_Instance_Cap
                          (Server_Instance,
                           Add_Segment_Endpoint,
                           Identifier,
                           Rose.Server.Create_Endpoint
                             (Add_Segment_Endpoint,
                              Identifier));
                     end if;
                     Cap :=
                       Rose.Server.Get_Instance_Cap
                         (Server_Instance,
                          Add_Segment_Endpoint,
                          Identifier);
                  else
                     Cap := Add_Segment_Cap;
                  end if;
                  Rose.System_Calls.Send_Cap (Parameters, Cap);
               end if;
               if 1 in First .. (First + Page - 1) then
                  if Add_Nonpersistent_Segment_Cap = Rose.Capabilities
                    .Null_Capability
                  then
                     if not Rose.Server.Has_Instance
                       (Server_Instance,
                        Add_Nonpersistent_Segment_Endpoint,
                        Identifier)
                     then
                        Rose.Server.Set_Instance_Cap
                          (Server_Instance,
                           Add_Nonpersistent_Segment_Endpoint,
                           Identifier,
                           Rose.Server.Create_Endpoint
                             (Add_Nonpersistent_Segment_Endpoint,
                              Identifier));
                     end if;
                     Cap :=
                       Rose.Server.Get_Instance_Cap
                         (Server_Instance,
                          Add_Nonpersistent_Segment_Endpoint,
                          Identifier);
                  else
                     Cap := Add_Nonpersistent_Segment_Cap;
                  end if;
                  Rose.System_Calls.Send_Cap (Parameters, Cap);
               end if;
               if 2 in First .. (First + Page - 1) then
                  if Published_Interface_Cap = Rose.Capabilities
                    .Null_Capability
                  then
                     if not Rose.Server.Has_Instance
                       (Server_Instance,
                        Published_Interface_Endpoint,
                        Identifier)
                     then
                        Rose.Server.Set_Instance_Cap
                          (Server_Instance,
                           Published_Interface_Endpoint,
                           Identifier,
                           Rose.Server.Create_Endpoint
                             (Published_Interface_Endpoint,
                              Identifier));
                     end if;
                     Cap :=
                       Rose.Server.Get_Instance_Cap
                         (Server_Instance,
                          Published_Interface_Endpoint,
                          Identifier);
                  else
                     Cap := Published_Interface_Cap;
                  end if;
                  Rose.System_Calls.Send_Cap (Parameters, Cap);
               end if;
               if 3 in First .. (First + Page - 1) then
                  if Destroy_Cap = Rose.Capabilities.Null_Capability then
                     if not Rose.Server.Has_Instance
                       (Server_Instance,
                        Destroy_Endpoint,
                        Identifier)
                     then
                        Rose.Server.Set_Instance_Cap
                          (Server_Instance,
                           Destroy_Endpoint,
                           Identifier,
                           Rose.Server.Create_Endpoint
                             (Destroy_Endpoint,
                              Identifier));
                     end if;
                     Cap :=
                       Rose.Server.Get_Instance_Cap
                         (Server_Instance,
                          Destroy_Endpoint,
                          Identifier);
                  else
                     Cap := Destroy_Cap;
                  end if;
                  Rose.System_Calls.Send_Cap (Parameters, Cap);
               end if;
               if 4 in First .. (First + Page - 1) then
                  if Get_Object_Id_Cap = Rose.Capabilities.Null_Capability then
                     if not Rose.Server.Has_Instance
                       (Server_Instance,
                        Get_Object_Id_Endpoint,
                        Identifier)
                     then
                        Rose.Server.Set_Instance_Cap
                          (Server_Instance,
                           Get_Object_Id_Endpoint,
                           Identifier,
                           Rose.Server.Create_Endpoint
                             (Get_Object_Id_Endpoint,
                              Identifier));
                     end if;
                     Cap :=
                       Rose.Server.Get_Instance_Cap
                         (Server_Instance,
                          Get_Object_Id_Endpoint,
                          Identifier);
                  else
                     Cap := Get_Object_Id_Cap;
                  end if;
                  Rose.System_Calls.Send_Cap (Parameters, Cap);
               end if;
               if 5 in First .. (First + Page - 1) then
                  if Heap_Interface_Cap = Rose.Capabilities.Null_Capability
                  then
                     if not Rose.Server.Has_Instance
                       (Server_Instance,
                        Heap_Interface_Endpoint,
                        Identifier)
                     then
                        Rose.Server.Set_Instance_Cap
                          (Server_Instance,
                           Heap_Interface_Endpoint,
                           Identifier,
                           Rose.Server.Create_Endpoint
                             (Heap_Interface_Endpoint,
                              Identifier));
                     end if;
                     Cap :=
                       Rose.Server.Get_Instance_Cap
                         (Server_Instance,
                          Heap_Interface_Endpoint,
                          Identifier);
                  else
                     Cap := Heap_Interface_Cap;
                  end if;
                  Rose.System_Calls.Send_Cap (Parameters, Cap);
               end if;
               if 6 in First .. (First + Page - 1) then
                  if Exit_Process_Cap = Rose.Capabilities.Null_Capability then
                     if not Rose.Server.Has_Instance
                       (Server_Instance,
                        Exit_Process_Endpoint,
                        Identifier)
                     then
                        Rose.Server.Set_Instance_Cap
                          (Server_Instance,
                           Exit_Process_Endpoint,
                           Identifier,
                           Rose.Server.Create_Endpoint
                             (Exit_Process_Endpoint,
                              Identifier));
                     end if;
                     Cap :=
                       Rose.Server.Get_Instance_Cap
                         (Server_Instance,
                          Exit_Process_Endpoint,
                          Identifier);
                  else
                     Cap := Exit_Process_Cap;
                  end if;
                  Rose.System_Calls.Send_Cap (Parameters, Cap);
               end if;
               if 7 in First .. (First + Page - 1) then
                  if Publish_Interface_Cap = Rose.Capabilities.Null_Capability
                  then
                     if not Rose.Server.Has_Instance
                       (Server_Instance,
                        Publish_Interface_Endpoint,
                        Identifier)
                     then
                        Rose.Server.Set_Instance_Cap
                          (Server_Instance,
                           Publish_Interface_Endpoint,
                           Identifier,
                           Rose.Server.Create_Endpoint
                             (Publish_Interface_Endpoint,
                              Identifier));
                     end if;
                     Cap :=
                       Rose.Server.Get_Instance_Cap
                         (Server_Instance,
                          Publish_Interface_Endpoint,
                          Identifier);
                  else
                     Cap := Publish_Interface_Cap;
                  end if;
                  Rose.System_Calls.Send_Cap (Parameters, Cap);
               end if;
            end if;
         else
            if Ancestor = 1 then
               if not Rose.Server.Has_Instance
                 (Server_Instance,
                  Segment_Interface,
                  Identifier)
               then
                  Rose.Server.Set_Instance_Cap
                    (Server_Instance,
                     Segment_Interface,
                     Identifier,
                     Rose.Server.Create_Endpoint
                       (Segment_Interface,
                        Identifier));
               end if;
               Rose.System_Calls.Send_Cap
                 (Parameters,
                  Rose.Server.Get_Instance_Cap
                    (Server_Instance,
                     Segment_Interface,
                     Identifier));
            else
               if Ancestor = 2 then
                  if not Rose.Server.Has_Instance
                    (Server_Instance,
                     Server_Interface,
                     Identifier)
                  then
                     Rose.Server.Set_Instance_Cap
                       (Server_Instance,
                        Server_Interface,
                        Identifier,
                        Rose.Server.Create_Endpoint
                          (Server_Interface,
                           Identifier));
                  end if;
                  Rose.System_Calls.Send_Cap
                    (Parameters,
                     Rose.Server.Get_Instance_Cap
                       (Server_Instance,
                        Server_Interface,
                        Identifier));
               else
                  if Ancestor = 3 then
                     if not Rose.Server.Has_Instance
                       (Server_Instance,
                        Cap_Interface,
                        Identifier)
                     then
                        Rose.Server.Set_Instance_Cap
                          (Server_Instance,
                           Cap_Interface,
                           Identifier,
                           Rose.Server.Create_Endpoint
                             (Cap_Interface,
                              Identifier));
                     end if;
                     Rose.System_Calls.Send_Cap
                       (Parameters,
                        Rose.Server.Get_Instance_Cap
                          (Server_Instance,
                           Cap_Interface,
                           Identifier));
                  else
                     Rose.System_Calls.Send_Error
                       (Parameters,
                        Rose.Invocation.Invalid_Operation);
                  end if;
               end if;
            end if;
         end if;
      end if;
   end Handle_Get_Process_Interface;

   ----------------------------------
   -- Handle_Get_Segment_Interface --
   ----------------------------------

   procedure Handle_Get_Segment_Interface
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
               if Add_Segment_Cap = Rose.Capabilities.Null_Capability then
                  if not Rose.Server.Has_Instance
                    (Server_Instance,
                     Add_Segment_Endpoint,
                     Identifier)
                  then
                     Rose.Server.Set_Instance_Cap
                       (Server_Instance,
                        Add_Segment_Endpoint,
                        Identifier,
                        Rose.Server.Create_Endpoint
                          (Add_Segment_Endpoint,
                           Identifier));
                  end if;
                  Cap :=
                    Rose.Server.Get_Instance_Cap
                      (Server_Instance,
                       Add_Segment_Endpoint,
                       Identifier);
               else
                  Cap := Add_Segment_Cap;
               end if;
               Rose.System_Calls.Send_Cap (Parameters, Cap);
            end if;
            if 1 in First .. (First + Page - 1) then
               if Add_Nonpersistent_Segment_Cap = Rose.Capabilities
                 .Null_Capability
               then
                  if not Rose.Server.Has_Instance
                    (Server_Instance,
                     Add_Nonpersistent_Segment_Endpoint,
                     Identifier)
                  then
                     Rose.Server.Set_Instance_Cap
                       (Server_Instance,
                        Add_Nonpersistent_Segment_Endpoint,
                        Identifier,
                        Rose.Server.Create_Endpoint
                          (Add_Nonpersistent_Segment_Endpoint,
                           Identifier));
                  end if;
                  Cap :=
                    Rose.Server.Get_Instance_Cap
                      (Server_Instance,
                       Add_Nonpersistent_Segment_Endpoint,
                       Identifier);
               else
                  Cap := Add_Nonpersistent_Segment_Cap;
               end if;
               Rose.System_Calls.Send_Cap (Parameters, Cap);
            end if;
         end if;
      end if;
   end Handle_Get_Segment_Interface;

   ---------------------------------
   -- Handle_Get_Server_Interface --
   ---------------------------------

   procedure Handle_Get_Server_Interface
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
               if Published_Interface_Cap = Rose.Capabilities.Null_Capability
               then
                  if not Rose.Server.Has_Instance
                    (Server_Instance,
                     Published_Interface_Endpoint,
                     Identifier)
                  then
                     Rose.Server.Set_Instance_Cap
                       (Server_Instance,
                        Published_Interface_Endpoint,
                        Identifier,
                        Rose.Server.Create_Endpoint
                          (Published_Interface_Endpoint,
                           Identifier));
                  end if;
                  Cap :=
                    Rose.Server.Get_Instance_Cap
                      (Server_Instance,
                       Published_Interface_Endpoint,
                       Identifier);
               else
                  Cap := Published_Interface_Cap;
               end if;
               Rose.System_Calls.Send_Cap (Parameters, Cap);
            end if;
         end if;
      end if;
   end Handle_Get_Server_Interface;

   ---------------------------
   -- Handle_Heap_Interface --
   ---------------------------

   procedure Handle_Heap_Interface
     (Parameters : in out Rose.Invocation.Invocation_Record)
   is
      Result : constant Rose.Capabilities.Capability :=
        Local_Heap_Interface (Parameters.Identifier);
   begin
      Rose.System_Calls.Initialize_Reply (Parameters, Parameters.Reply_Cap);
      Rose.System_Calls.Send_Cap (Parameters, Result);
   end Handle_Heap_Interface;

   ------------------------------
   -- Handle_Publish_Interface --
   ------------------------------

   procedure Handle_Publish_Interface
     (Parameters : in out Rose.Invocation.Invocation_Record)
   is
      Interface_Cap : constant Rose.Capabilities.Capability :=
        Rose.Invocation.Sent_Cap (Parameters, 0);
   begin
      Local_Publish_Interface (Parameters.Identifier, Interface_Cap);
      Rose.System_Calls.Initialize_Reply (Parameters, Parameters.Reply_Cap);
   end Handle_Publish_Interface;

   --------------------------------
   -- Handle_Published_Interface --
   --------------------------------

   procedure Handle_Published_Interface
     (Parameters : in out Rose.Invocation.Invocation_Record)
   is
      Result : constant Rose.Capabilities.Capability :=
        Local_Published_Interface (Parameters.Identifier);
   begin
      Rose.System_Calls.Initialize_Reply (Parameters, Parameters.Reply_Cap);
      Rose.System_Calls.Send_Cap (Parameters, Result);
   end Handle_Published_Interface;

   -----------------------
   -- Publish_Interface --
   -----------------------

   procedure Publish_Interface
     (Server_Context            : in out Rose.Server.Server_Context;
      Add_Segment               : Add_Segment_Handler;
      Add_Nonpersistent_Segment : Add_Nonpersistent_Segment_Handler;
      Published_Interface       : Published_Interface_Handler;
      Destroy                   : Destroy_Handler;
      Get_Object_Id             : Get_Object_Id_Handler;
      Heap_Interface            : Heap_Interface_Handler;
      Exit_Process              : Exit_Process_Handler;
      Publish_Interface         : Publish_Interface_Handler)
   is
   begin
      Local_Add_Segment := Add_Segment;
      Local_Add_Nonpersistent_Segment := Add_Nonpersistent_Segment;
      Local_Published_Interface := Published_Interface;
      Local_Destroy := Destroy;
      Local_Get_Object_Id := Get_Object_Id;
      Local_Heap_Interface := Heap_Interface;
      Local_Exit_Process := Exit_Process;
      Local_Publish_Interface := Publish_Interface;
      Add_Segment_Cap := Rose.Server.Create_Endpoint (Add_Segment_Endpoint);
      Add_Nonpersistent_Segment_Cap :=
        Rose.Server.Create_Endpoint (Add_Nonpersistent_Segment_Endpoint);
      Published_Interface_Cap :=
        Rose.Server.Create_Endpoint (Published_Interface_Endpoint);
      Destroy_Cap := Rose.Server.Create_Endpoint (Destroy_Endpoint);
      Get_Object_Id_Cap :=
        Rose.Server.Create_Endpoint (Get_Object_Id_Endpoint);
      Heap_Interface_Cap :=
        Rose.Server.Create_Endpoint (Heap_Interface_Endpoint);
      Exit_Process_Cap := Rose.Server.Create_Endpoint (Exit_Process_Endpoint);
      Publish_Interface_Cap :=
        Rose.Server.Create_Endpoint (Publish_Interface_Endpoint);
      Published_Cap := Rose.Server.Create_Endpoint (Process_Interface);
      Rose.Server.Register_Handler
        (Server_Context,
         Segment_Interface,
         Handle_Get_Segment_Interface'Access,
         Owns_Identifier'Access);
      Rose.Server.Register_Handler
        (Server_Context,
         Server_Interface,
         Handle_Get_Server_Interface'Access,
         Owns_Identifier'Access);
      Rose.Server.Register_Handler
        (Server_Context,
         Cap_Interface,
         Handle_Get_Cap_Interface'Access,
         Owns_Identifier'Access);
      Rose.Server.Register_Handler
        (Server_Context,
         Process_Interface,
         Handle_Get_Process_Interface'Access,
         Owns_Identifier'Access);
      Rose.Server.Register_Handler
        (Server_Context,
         Add_Segment_Endpoint,
         Handle_Add_Segment'Access,
         Owns_Identifier'Access);
      Rose.Server.Register_Handler
        (Server_Context,
         Add_Nonpersistent_Segment_Endpoint,
         Handle_Add_Nonpersistent_Segment'Access,
         Owns_Identifier'Access);
      Rose.Server.Register_Handler
        (Server_Context,
         Published_Interface_Endpoint,
         Handle_Published_Interface'Access,
         Owns_Identifier'Access);
      Rose.Server.Register_Handler
        (Server_Context,
         Destroy_Endpoint,
         Handle_Destroy'Access,
         Owns_Identifier'Access);
      Rose.Server.Register_Handler
        (Server_Context,
         Get_Object_Id_Endpoint,
         Handle_Get_Object_Id'Access,
         Owns_Identifier'Access);
      Rose.Server.Register_Handler
        (Server_Context,
         Heap_Interface_Endpoint,
         Handle_Heap_Interface'Access,
         Owns_Identifier'Access);
      Rose.Server.Register_Handler
        (Server_Context,
         Exit_Process_Endpoint,
         Handle_Exit_Process'Access,
         Owns_Identifier'Access);
      Rose.Server.Register_Handler
        (Server_Context,
         Publish_Interface_Endpoint,
         Handle_Publish_Interface'Access,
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

end Rose.Interfaces.Process.Server;
