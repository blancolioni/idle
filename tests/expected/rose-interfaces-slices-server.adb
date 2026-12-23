with Rose.Invocation;
with Rose.System_Calls;

package body Rose.Interfaces.Slices.Server is

   Server_Instance    : Rose.Server.Server_Instance;

   Local_Read         : Read_Handler;

   Read_Cap           : Rose.Capabilities.Capability :=
     Rose.Capabilities.Null_Capability;

   Local_Read_Storage : Read_Storage_Handler;

   Read_Storage_Cap   : Rose.Capabilities.Capability :=
     Rose.Capabilities.Null_Capability;

   Local_Read_Count   : Read_Count_Handler;

   Read_Count_Cap     : Rose.Capabilities.Capability :=
     Rose.Capabilities.Null_Capability;

   Local_Position     : Position_Handler;

   Position_Cap       : Rose.Capabilities.Capability :=
     Rose.Capabilities.Null_Capability;

   Published_Cap      : Rose.Capabilities.Capability :=
     Rose.Capabilities.Null_Capability;

   Local_Owns         : Owns_Function := null;

   ---------------------
   -- Owns_Identifier --
   ---------------------

   function Owns_Identifier
     (Identifier : Rose.Objects.Capability_Identifier)
      return Boolean
   is (Local_Owns = null or else Local_Owns (Identifier));

   procedure Handle_Get_Slices_Interface
     (Parameters : in out Rose.Invocation.Invocation_Record);

   procedure Handle_Read
     (Parameters : in out Rose.Invocation.Invocation_Record);

   procedure Handle_Read_Storage
     (Parameters : in out Rose.Invocation.Invocation_Record);

   procedure Handle_Read_Count
     (Parameters : in out Rose.Invocation.Invocation_Record);

   procedure Handle_Position
     (Parameters : in out Rose.Invocation.Invocation_Record);

   ----------------------
   -- Attach_Interface --
   ----------------------

   procedure Attach_Interface
     (Server_Context : in out Rose.Server.Server_Context;
      Read           : Read_Handler;
      Read_Storage   : Read_Storage_Handler;
      Read_Count     : Read_Count_Handler;
      Position       : Position_Handler;
      Instanced      : Boolean := False)
   is
   begin
      Local_Read := Read;
      Local_Read_Storage := Read_Storage;
      Local_Read_Count := Read_Count;
      Local_Position := Position;
      Rose.Server.Register_Handler
        (Server_Context,
         Slices_Interface,
         Handle_Get_Slices_Interface'Access,
         Owns_Identifier'Access);
      if not Instanced then
         Read_Cap := Rose.Server.Create_Endpoint (Read_Endpoint);
         Read_Storage_Cap :=
           Rose.Server.Create_Endpoint (Read_Storage_Endpoint);
         Read_Count_Cap := Rose.Server.Create_Endpoint (Read_Count_Endpoint);
         Position_Cap := Rose.Server.Create_Endpoint (Position_Endpoint);
         Rose.Server.Create_Anonymous_Endpoint (Slices_Interface);
      end if;
      Rose.Server.Register_Handler
        (Server_Context,
         Read_Endpoint,
         Handle_Read'Access,
         Owns_Identifier'Access);
      Rose.Server.Register_Handler
        (Server_Context,
         Read_Storage_Endpoint,
         Handle_Read_Storage'Access,
         Owns_Identifier'Access);
      Rose.Server.Register_Handler
        (Server_Context,
         Read_Count_Endpoint,
         Handle_Read_Count'Access,
         Owns_Identifier'Access);
      Rose.Server.Register_Handler
        (Server_Context,
         Position_Endpoint,
         Handle_Position'Access,
         Owns_Identifier'Access);
      Rose.Server.Declare_Members
        (Slices_Interface,
         (Read_Endpoint,
          Read_Storage_Endpoint,
          Read_Count_Endpoint,
          Position_Endpoint));
   end Attach_Interface;

   -------------------
   -- Create_Server --
   -------------------

   procedure Create_Server
     (Server_Context : in out Rose.Server.Server_Context;
      Read           : Read_Handler;
      Read_Storage   : Read_Storage_Handler;
      Read_Count     : Read_Count_Handler;
      Position       : Position_Handler;
      Instanced      : Boolean := False)
   is
   begin
      Attach_Interface
        (Server_Context,
         Read,
         Read_Storage,
         Read_Count,
         Position,
         Instanced);
   end Create_Server;

   ----------------------
   -- Get_Position_Cap --
   ----------------------

   function Get_Position_Cap
      return Rose.Capabilities.Capability
   is (Position_Cap);

   ------------------
   -- Get_Read_Cap --
   ------------------

   function Get_Read_Cap return Rose.Capabilities.Capability is (Read_Cap);

   ------------------------
   -- Get_Read_Count_Cap --
   ------------------------

   function Get_Read_Count_Cap
      return Rose.Capabilities.Capability
   is (Read_Count_Cap);

   --------------------------
   -- Get_Read_Storage_Cap --
   --------------------------

   function Get_Read_Storage_Cap
      return Rose.Capabilities.Capability
   is (Read_Storage_Cap);

   ---------------------------------
   -- Handle_Get_Slices_Interface --
   ---------------------------------

   procedure Handle_Get_Slices_Interface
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
         if First >= 4 then
            Rose.System_Calls.Send_Error
              (Parameters,
               Rose.Invocation.Invalid_Operation);
         else
            if 0 in First .. (First + Page - 1) then
               if Read_Cap = Rose.Capabilities.Null_Capability then
                  if not Rose.Server.Has_Instance
                    (Server_Instance,
                     Read_Endpoint,
                     Identifier)
                  then
                     Rose.Server.Set_Instance_Cap
                       (Server_Instance,
                        Read_Endpoint,
                        Identifier,
                        Rose.Server.Create_Endpoint
                          (Read_Endpoint,
                           Identifier));
                  end if;
                  Cap :=
                    Rose.Server.Get_Instance_Cap
                      (Server_Instance,
                       Read_Endpoint,
                       Identifier);
               else
                  Cap := Read_Cap;
               end if;
               Rose.System_Calls.Send_Cap (Parameters, Cap);
            end if;
            if 1 in First .. (First + Page - 1) then
               if Read_Storage_Cap = Rose.Capabilities.Null_Capability then
                  if not Rose.Server.Has_Instance
                    (Server_Instance,
                     Read_Storage_Endpoint,
                     Identifier)
                  then
                     Rose.Server.Set_Instance_Cap
                       (Server_Instance,
                        Read_Storage_Endpoint,
                        Identifier,
                        Rose.Server.Create_Endpoint
                          (Read_Storage_Endpoint,
                           Identifier));
                  end if;
                  Cap :=
                    Rose.Server.Get_Instance_Cap
                      (Server_Instance,
                       Read_Storage_Endpoint,
                       Identifier);
               else
                  Cap := Read_Storage_Cap;
               end if;
               Rose.System_Calls.Send_Cap (Parameters, Cap);
            end if;
            if 2 in First .. (First + Page - 1) then
               if Read_Count_Cap = Rose.Capabilities.Null_Capability then
                  if not Rose.Server.Has_Instance
                    (Server_Instance,
                     Read_Count_Endpoint,
                     Identifier)
                  then
                     Rose.Server.Set_Instance_Cap
                       (Server_Instance,
                        Read_Count_Endpoint,
                        Identifier,
                        Rose.Server.Create_Endpoint
                          (Read_Count_Endpoint,
                           Identifier));
                  end if;
                  Cap :=
                    Rose.Server.Get_Instance_Cap
                      (Server_Instance,
                       Read_Count_Endpoint,
                       Identifier);
               else
                  Cap := Read_Count_Cap;
               end if;
               Rose.System_Calls.Send_Cap (Parameters, Cap);
            end if;
            if 3 in First .. (First + Page - 1) then
               if Position_Cap = Rose.Capabilities.Null_Capability then
                  if not Rose.Server.Has_Instance
                    (Server_Instance,
                     Position_Endpoint,
                     Identifier)
                  then
                     Rose.Server.Set_Instance_Cap
                       (Server_Instance,
                        Position_Endpoint,
                        Identifier,
                        Rose.Server.Create_Endpoint
                          (Position_Endpoint,
                           Identifier));
                  end if;
                  Cap :=
                    Rose.Server.Get_Instance_Cap
                      (Server_Instance,
                       Position_Endpoint,
                       Identifier);
               else
                  Cap := Position_Cap;
               end if;
               Rose.System_Calls.Send_Cap (Parameters, Cap);
            end if;
         end if;
      end if;
   end Handle_Get_Slices_Interface;

   ---------------------
   -- Handle_Position --
   ---------------------

   procedure Handle_Position
     (Parameters : in out Rose.Invocation.Invocation_Record)
   is
      Offset : System.Storage_Elements.Storage_Offset;
   begin
      Local_Position (Parameters.Identifier, Offset);
      Rose.System_Calls.Initialize_Reply (Parameters, Parameters.Reply_Cap);
      Rose.System_Calls.Send_Storage_Offset (Parameters, Offset);
   end Handle_Position;

   -----------------
   -- Handle_Read --
   -----------------

   procedure Handle_Read
     (Parameters : in out Rose.Invocation.Invocation_Record)
   is
      Buffer : System.Storage_Elements.Storage_Array
        (1 .. Rose.Invocation.Sent_Buffer_Length (Parameters))
        with Import, Address => Parameters.Buffer_Address;
      Last   : System.Storage_Elements.Storage_Offset;
   begin
      Local_Read (Parameters.Identifier, Buffer, Last);
      Rose.System_Calls.Initialize_Reply (Parameters, Parameters.Reply_Cap);
      Rose.System_Calls.Send_Storage_Offset (Parameters, Last);
   end Handle_Read;

   -----------------------
   -- Handle_Read_Count --
   -----------------------

   procedure Handle_Read_Count
     (Parameters : in out Rose.Invocation.Invocation_Record)
   is
      Buffer : System.Storage_Elements.Storage_Array
        (1 .. Rose.Invocation.Sent_Buffer_Length (Parameters))
        with Import, Address => Parameters.Buffer_Address;
      Count  : System.Storage_Elements.Storage_Count;
   begin
      Local_Read_Count (Parameters.Identifier, Buffer, Count);
      Rose.System_Calls.Initialize_Reply (Parameters, Parameters.Reply_Cap);
      Rose.System_Calls.Send_Storage_Offset (Parameters, Count);
   end Handle_Read_Count;

   -------------------------
   -- Handle_Read_Storage --
   -------------------------

   procedure Handle_Read_Storage
     (Parameters : in out Rose.Invocation.Invocation_Record)
   is
      Data : System.Storage_Elements.Storage_Array
        (1 .. Rose.Invocation.Sent_Buffer_Length (Parameters))
        with Import, Address => Parameters.Buffer_Address;
      Last : System.Storage_Elements.Storage_Offset;
   begin
      Local_Read_Storage (Parameters.Identifier, Data, Last);
      Rose.System_Calls.Initialize_Reply (Parameters, Parameters.Reply_Cap);
      Rose.System_Calls.Send_Storage_Offset (Parameters, Last);
   end Handle_Read_Storage;

   -----------------------
   -- Publish_Interface --
   -----------------------

   procedure Publish_Interface
     (Server_Context : in out Rose.Server.Server_Context;
      Read           : Read_Handler;
      Read_Storage   : Read_Storage_Handler;
      Read_Count     : Read_Count_Handler;
      Position       : Position_Handler)
   is
   begin
      Local_Read := Read;
      Local_Read_Storage := Read_Storage;
      Local_Read_Count := Read_Count;
      Local_Position := Position;
      Read_Cap := Rose.Server.Create_Endpoint (Read_Endpoint);
      Read_Storage_Cap := Rose.Server.Create_Endpoint (Read_Storage_Endpoint);
      Read_Count_Cap := Rose.Server.Create_Endpoint (Read_Count_Endpoint);
      Position_Cap := Rose.Server.Create_Endpoint (Position_Endpoint);
      Published_Cap := Rose.Server.Create_Endpoint (Slices_Interface);
      Rose.Server.Register_Handler
        (Server_Context,
         Slices_Interface,
         Handle_Get_Slices_Interface'Access,
         Owns_Identifier'Access);
      Rose.Server.Register_Handler
        (Server_Context,
         Read_Endpoint,
         Handle_Read'Access,
         Owns_Identifier'Access);
      Rose.Server.Register_Handler
        (Server_Context,
         Read_Storage_Endpoint,
         Handle_Read_Storage'Access,
         Owns_Identifier'Access);
      Rose.Server.Register_Handler
        (Server_Context,
         Read_Count_Endpoint,
         Handle_Read_Count'Access,
         Owns_Identifier'Access);
      Rose.Server.Register_Handler
        (Server_Context,
         Position_Endpoint,
         Handle_Position'Access,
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

end Rose.Interfaces.Slices.Server;
