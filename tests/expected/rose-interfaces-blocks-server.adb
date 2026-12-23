with Rose.Invocation;
with Rose.System_Calls;

package body Rose.Interfaces.Blocks.Server is

   Server_Instance : Rose.Server.Server_Instance;

   Local_Size      : Size_Handler;

   Size_Cap        : Rose.Capabilities.Capability :=
     Rose.Capabilities.Null_Capability;

   Local_Put       : Put_Handler;

   Put_Cap         : Rose.Capabilities.Capability :=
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

   procedure Handle_Get_Blocks_Interface
     (Parameters : in out Rose.Invocation.Invocation_Record);

   procedure Handle_Size
     (Parameters : in out Rose.Invocation.Invocation_Record);

   procedure Handle_Put
     (Parameters : in out Rose.Invocation.Invocation_Record);

   ----------------------
   -- Attach_Interface --
   ----------------------

   procedure Attach_Interface
     (Server_Context : in out Rose.Server.Server_Context;
      Size           : Size_Handler;
      Put            : Put_Handler;
      Instanced      : Boolean := False)
   is
   begin
      Local_Size := Size;
      Local_Put := Put;
      Rose.Server.Register_Handler
        (Server_Context,
         Blocks_Interface,
         Handle_Get_Blocks_Interface'Access,
         Owns_Identifier'Access);
      if not Instanced then
         Size_Cap := Rose.Server.Create_Endpoint (Size_Endpoint);
         Put_Cap := Rose.Server.Create_Endpoint (Put_Endpoint);
         Rose.Server.Create_Anonymous_Endpoint (Blocks_Interface);
      end if;
      Rose.Server.Register_Handler
        (Server_Context,
         Size_Endpoint,
         Handle_Size'Access,
         Owns_Identifier'Access);
      Rose.Server.Register_Handler
        (Server_Context,
         Put_Endpoint,
         Handle_Put'Access,
         Owns_Identifier'Access);
      Rose.Server.Declare_Members
        (Blocks_Interface,
         (Size_Endpoint,
          Put_Endpoint));
   end Attach_Interface;

   -------------------
   -- Create_Server --
   -------------------

   procedure Create_Server
     (Server_Context : in out Rose.Server.Server_Context;
      Size           : Size_Handler;
      Put            : Put_Handler;
      Instanced      : Boolean := False)
   is
   begin
      Attach_Interface (Server_Context, Size, Put, Instanced);
   end Create_Server;

   -----------------
   -- Get_Put_Cap --
   -----------------

   function Get_Put_Cap return Rose.Capabilities.Capability is (Put_Cap);

   ------------------
   -- Get_Size_Cap --
   ------------------

   function Get_Size_Cap return Rose.Capabilities.Capability is (Size_Cap);

   ---------------------------------
   -- Handle_Get_Blocks_Interface --
   ---------------------------------

   procedure Handle_Get_Blocks_Interface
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
               if Size_Cap = Rose.Capabilities.Null_Capability then
                  if not Rose.Server.Has_Instance
                    (Server_Instance,
                     Size_Endpoint,
                     Identifier)
                  then
                     Rose.Server.Set_Instance_Cap
                       (Server_Instance,
                        Size_Endpoint,
                        Identifier,
                        Rose.Server.Create_Endpoint
                          (Size_Endpoint,
                           Identifier));
                  end if;
                  Cap :=
                    Rose.Server.Get_Instance_Cap
                      (Server_Instance,
                       Size_Endpoint,
                       Identifier);
               else
                  Cap := Size_Cap;
               end if;
               Rose.System_Calls.Send_Cap (Parameters, Cap);
            end if;
            if 1 in First .. (First + Page - 1) then
               if Put_Cap = Rose.Capabilities.Null_Capability then
                  if not Rose.Server.Has_Instance
                    (Server_Instance,
                     Put_Endpoint,
                     Identifier)
                  then
                     Rose.Server.Set_Instance_Cap
                       (Server_Instance,
                        Put_Endpoint,
                        Identifier,
                        Rose.Server.Create_Endpoint
                          (Put_Endpoint,
                           Identifier));
                  end if;
                  Cap :=
                    Rose.Server.Get_Instance_Cap
                      (Server_Instance,
                       Put_Endpoint,
                       Identifier);
               else
                  Cap := Put_Cap;
               end if;
               Rose.System_Calls.Send_Cap (Parameters, Cap);
            end if;
         end if;
      end if;
   end Handle_Get_Blocks_Interface;

   ----------------
   -- Handle_Put --
   ----------------

   procedure Handle_Put
     (Parameters : in out Rose.Invocation.Invocation_Record)
   is
      Index : constant Positive :=
        Positive (Rose.System_Calls.Get_Word (Parameters, 0));
      Data  : System.Storage_Elements.Storage_Array
        (1 .. Rose.Invocation.Sent_Buffer_Length (Parameters))
        with Import, Address => Parameters.Buffer_Address;
   begin
      Local_Put (Parameters.Identifier, Index, Data);
      Rose.System_Calls.Initialize_Reply (Parameters, Parameters.Reply_Cap);
   end Handle_Put;

   -----------------
   -- Handle_Size --
   -----------------

   procedure Handle_Size
     (Parameters : in out Rose.Invocation.Invocation_Record)
   is
      Result : constant System.Storage_Elements.Storage_Count :=
        Local_Size (Parameters.Identifier);
   begin
      Rose.System_Calls.Initialize_Reply (Parameters, Parameters.Reply_Cap);
      Rose.System_Calls.Send_Storage_Offset (Parameters, Result);
   end Handle_Size;

   -----------------------
   -- Publish_Interface --
   -----------------------

   procedure Publish_Interface
     (Server_Context : in out Rose.Server.Server_Context;
      Size           : Size_Handler;
      Put            : Put_Handler)
   is
   begin
      Local_Size := Size;
      Local_Put := Put;
      Size_Cap := Rose.Server.Create_Endpoint (Size_Endpoint);
      Put_Cap := Rose.Server.Create_Endpoint (Put_Endpoint);
      Published_Cap := Rose.Server.Create_Endpoint (Blocks_Interface);
      Rose.Server.Register_Handler
        (Server_Context,
         Blocks_Interface,
         Handle_Get_Blocks_Interface'Access,
         Owns_Identifier'Access);
      Rose.Server.Register_Handler
        (Server_Context,
         Size_Endpoint,
         Handle_Size'Access,
         Owns_Identifier'Access);
      Rose.Server.Register_Handler
        (Server_Context,
         Put_Endpoint,
         Handle_Put'Access,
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

end Rose.Interfaces.Blocks.Server;
