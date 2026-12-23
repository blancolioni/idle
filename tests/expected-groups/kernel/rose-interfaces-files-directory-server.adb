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
               if Entry_Count_Cap = Rose.Capabilities.Null_Capability then
                  if not Rose.Server.Has_Instance
                    (Server_Instance,
                     Entry_Count_Endpoint,
                     Identifier)
                  then
                     Rose.Server.Set_Instance_Cap
                       (Server_Instance,
                        Entry_Count_Endpoint,
                        Identifier,
                        Rose.Server.Create_Endpoint
                          (Entry_Count_Endpoint,
                           Identifier));
                  end if;
                  Cap :=
                    Rose.Server.Get_Instance_Cap
                      (Server_Instance,
                       Entry_Count_Endpoint,
                       Identifier);
               else
                  Cap := Entry_Count_Cap;
               end if;
               Rose.System_Calls.Send_Cap (Parameters, Cap);
            end if;
         end if;
      end if;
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
