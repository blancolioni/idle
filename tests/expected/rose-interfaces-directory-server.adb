with Rose.Invocation;
with Rose.System_Calls;

package body Rose.Interfaces.Directory.Server is

   Server_Instance             : Rose.Server.Server_Instance;

   Local_Directory_Entry_Count : Directory_Entry_Count_Handler;

   Directory_Entry_Count_Cap   : Rose.Capabilities.Capability :=
     Rose.Capabilities.Null_Capability;

   Local_Directory_Entry_Name  : Directory_Entry_Name_Handler;

   Directory_Entry_Name_Cap    : Rose.Capabilities.Capability :=
     Rose.Capabilities.Null_Capability;

   Local_Directory_Entry_Kind  : Directory_Entry_Kind_Handler;

   Directory_Entry_Kind_Cap    : Rose.Capabilities.Capability :=
     Rose.Capabilities.Null_Capability;

   Local_Directory_Entry_Size  : Directory_Entry_Size_Handler;

   Directory_Entry_Size_Cap    : Rose.Capabilities.Capability :=
     Rose.Capabilities.Null_Capability;

   Local_Find_Entry            : Find_Entry_Handler;

   Find_Entry_Cap              : Rose.Capabilities.Capability :=
     Rose.Capabilities.Null_Capability;

   Local_Get_Ordinary_File     : Get_Ordinary_File_Handler;

   Get_Ordinary_File_Cap       : Rose.Capabilities.Capability :=
     Rose.Capabilities.Null_Capability;

   Local_Get_Directory         : Get_Directory_Handler;

   Get_Directory_Cap           : Rose.Capabilities.Capability :=
     Rose.Capabilities.Null_Capability;

   Published_Cap               : Rose.Capabilities.Capability :=
     Rose.Capabilities.Null_Capability;

   Local_Owns                  : Owns_Function := null;

   ---------------------
   -- Owns_Identifier --
   ---------------------

   function Owns_Identifier
     (Identifier : Rose.Objects.Capability_Identifier)
      return Boolean
   is (Local_Owns = null or else Local_Owns (Identifier));

   procedure Handle_Get_Directory_Interface
     (Parameters : in out Rose.Invocation.Invocation_Record);

   procedure Handle_Directory_Entry_Count
     (Parameters : in out Rose.Invocation.Invocation_Record);

   procedure Handle_Directory_Entry_Name
     (Parameters : in out Rose.Invocation.Invocation_Record);

   procedure Handle_Directory_Entry_Kind
     (Parameters : in out Rose.Invocation.Invocation_Record);

   procedure Handle_Directory_Entry_Size
     (Parameters : in out Rose.Invocation.Invocation_Record);

   procedure Handle_Find_Entry
     (Parameters : in out Rose.Invocation.Invocation_Record);

   procedure Handle_Get_Ordinary_File
     (Parameters : in out Rose.Invocation.Invocation_Record);

   procedure Handle_Get_Directory
     (Parameters : in out Rose.Invocation.Invocation_Record);

   ----------------------
   -- Attach_Interface --
   ----------------------

   procedure Attach_Interface
     (Server_Context        : in out Rose.Server.Server_Context;
      Directory_Entry_Count : Directory_Entry_Count_Handler;
      Directory_Entry_Name  : Directory_Entry_Name_Handler;
      Directory_Entry_Kind  : Directory_Entry_Kind_Handler;
      Directory_Entry_Size  : Directory_Entry_Size_Handler;
      Find_Entry            : Find_Entry_Handler;
      Get_Ordinary_File     : Get_Ordinary_File_Handler;
      Get_Directory         : Get_Directory_Handler;
      Instanced             : Boolean := False)
   is
   begin
      Local_Directory_Entry_Count := Directory_Entry_Count;
      Local_Directory_Entry_Name := Directory_Entry_Name;
      Local_Directory_Entry_Kind := Directory_Entry_Kind;
      Local_Directory_Entry_Size := Directory_Entry_Size;
      Local_Find_Entry := Find_Entry;
      Local_Get_Ordinary_File := Get_Ordinary_File;
      Local_Get_Directory := Get_Directory;
      Rose.Server.Register_Handler
        (Server_Context,
         Directory_Interface,
         Handle_Get_Directory_Interface'Access,
         Owns_Identifier'Access);
      if not Instanced then
         Directory_Entry_Count_Cap :=
           Rose.Server.Create_Endpoint (Directory_Entry_Count_Endpoint);
         Directory_Entry_Name_Cap :=
           Rose.Server.Create_Endpoint (Directory_Entry_Name_Endpoint);
         Directory_Entry_Kind_Cap :=
           Rose.Server.Create_Endpoint (Directory_Entry_Kind_Endpoint);
         Directory_Entry_Size_Cap :=
           Rose.Server.Create_Endpoint (Directory_Entry_Size_Endpoint);
         Find_Entry_Cap := Rose.Server.Create_Endpoint (Find_Entry_Endpoint);
         Get_Ordinary_File_Cap :=
           Rose.Server.Create_Endpoint (Get_Ordinary_File_Endpoint);
         Get_Directory_Cap :=
           Rose.Server.Create_Endpoint (Get_Directory_Endpoint);
         Rose.Server.Create_Anonymous_Endpoint (Directory_Interface);
      end if;
      Rose.Server.Register_Handler
        (Server_Context,
         Directory_Entry_Count_Endpoint,
         Handle_Directory_Entry_Count'Access,
         Owns_Identifier'Access);
      Rose.Server.Register_Handler
        (Server_Context,
         Directory_Entry_Name_Endpoint,
         Handle_Directory_Entry_Name'Access,
         Owns_Identifier'Access);
      Rose.Server.Register_Handler
        (Server_Context,
         Directory_Entry_Kind_Endpoint,
         Handle_Directory_Entry_Kind'Access,
         Owns_Identifier'Access);
      Rose.Server.Register_Handler
        (Server_Context,
         Directory_Entry_Size_Endpoint,
         Handle_Directory_Entry_Size'Access,
         Owns_Identifier'Access);
      Rose.Server.Register_Handler
        (Server_Context,
         Find_Entry_Endpoint,
         Handle_Find_Entry'Access,
         Owns_Identifier'Access);
      Rose.Server.Register_Handler
        (Server_Context,
         Get_Ordinary_File_Endpoint,
         Handle_Get_Ordinary_File'Access,
         Owns_Identifier'Access);
      Rose.Server.Register_Handler
        (Server_Context,
         Get_Directory_Endpoint,
         Handle_Get_Directory'Access,
         Owns_Identifier'Access);
      Rose.Server.Declare_Members
        (Directory_Interface,
         (Directory_Entry_Count_Endpoint,
          Directory_Entry_Name_Endpoint,
          Directory_Entry_Kind_Endpoint,
          Directory_Entry_Size_Endpoint,
          Find_Entry_Endpoint,
          Get_Ordinary_File_Endpoint,
          Get_Directory_Endpoint));
   end Attach_Interface;

   -------------------
   -- Create_Server --
   -------------------

   procedure Create_Server
     (Server_Context        : in out Rose.Server.Server_Context;
      Directory_Entry_Count : Directory_Entry_Count_Handler;
      Directory_Entry_Name  : Directory_Entry_Name_Handler;
      Directory_Entry_Kind  : Directory_Entry_Kind_Handler;
      Directory_Entry_Size  : Directory_Entry_Size_Handler;
      Find_Entry            : Find_Entry_Handler;
      Get_Ordinary_File     : Get_Ordinary_File_Handler;
      Get_Directory         : Get_Directory_Handler;
      Instanced             : Boolean := False)
   is
   begin
      Attach_Interface
        (Server_Context,
         Directory_Entry_Count,
         Directory_Entry_Name,
         Directory_Entry_Kind,
         Directory_Entry_Size,
         Find_Entry,
         Get_Ordinary_File,
         Get_Directory,
         Instanced);
   end Create_Server;

   -----------------------------------
   -- Get_Directory_Entry_Count_Cap --
   -----------------------------------

   function Get_Directory_Entry_Count_Cap
      return Rose.Capabilities.Capability
   is (Directory_Entry_Count_Cap);

   ----------------------------------
   -- Get_Directory_Entry_Kind_Cap --
   ----------------------------------

   function Get_Directory_Entry_Kind_Cap
      return Rose.Capabilities.Capability
   is (Directory_Entry_Kind_Cap);

   ----------------------------------
   -- Get_Directory_Entry_Name_Cap --
   ----------------------------------

   function Get_Directory_Entry_Name_Cap
      return Rose.Capabilities.Capability
   is (Directory_Entry_Name_Cap);

   ----------------------------------
   -- Get_Directory_Entry_Size_Cap --
   ----------------------------------

   function Get_Directory_Entry_Size_Cap
      return Rose.Capabilities.Capability
   is (Directory_Entry_Size_Cap);

   ------------------------
   -- Get_Find_Entry_Cap --
   ------------------------

   function Get_Find_Entry_Cap
      return Rose.Capabilities.Capability
   is (Find_Entry_Cap);

   ---------------------------
   -- Get_Get_Directory_Cap --
   ---------------------------

   function Get_Get_Directory_Cap
      return Rose.Capabilities.Capability
   is (Get_Directory_Cap);

   -------------------------------
   -- Get_Get_Ordinary_File_Cap --
   -------------------------------

   function Get_Get_Ordinary_File_Cap
      return Rose.Capabilities.Capability
   is (Get_Ordinary_File_Cap);

   ----------------------------------
   -- Handle_Directory_Entry_Count --
   ----------------------------------

   procedure Handle_Directory_Entry_Count
     (Parameters : in out Rose.Invocation.Invocation_Record)
   is
      Result : constant Natural :=
        Local_Directory_Entry_Count (Parameters.Identifier);
   begin
      Rose.System_Calls.Initialize_Reply (Parameters, Parameters.Reply_Cap);
      Rose.System_Calls.Send_Word (Parameters, Result);
   end Handle_Directory_Entry_Count;

   ---------------------------------
   -- Handle_Directory_Entry_Kind --
   ---------------------------------

   procedure Handle_Directory_Entry_Kind
     (Parameters : in out Rose.Invocation.Invocation_Record)
   is
      Index  : constant Positive :=
        Positive (Rose.System_Calls.Get_Word (Parameters, 0));
      Result : constant Rose.Interfaces.Directory.File_Kind :=
        Local_Directory_Entry_Kind (Parameters.Identifier, Index);
   begin
      Rose.System_Calls.Initialize_Reply (Parameters, Parameters.Reply_Cap);
      Rose.System_Calls.Send_Word
        (Parameters,
         Natural (Rose.Interfaces.Directory.File_Kind'Pos (Result)));
   end Handle_Directory_Entry_Kind;

   ---------------------------------
   -- Handle_Directory_Entry_Name --
   ---------------------------------

   procedure Handle_Directory_Entry_Name
     (Parameters : in out Rose.Invocation.Invocation_Record)
   is
      Index  : constant Positive :=
        Positive (Rose.System_Calls.Get_Word (Parameters, 0));
      Last   : Natural := 0;
      Result : String
        (1 .. Natural (Rose.Invocation.Sent_Buffer_Length (Parameters)))
        with Import, Address => Parameters.Buffer_Address;
   begin
      Local_Directory_Entry_Name (Parameters.Identifier, Index, Result, Last);
      Rose.System_Calls.Initialize_Reply (Parameters, Parameters.Reply_Cap);
      Rose.System_Calls.Send_Word (Parameters, Last);
   end Handle_Directory_Entry_Name;

   ---------------------------------
   -- Handle_Directory_Entry_Size --
   ---------------------------------

   procedure Handle_Directory_Entry_Size
     (Parameters : in out Rose.Invocation.Invocation_Record)
   is
      Index  : constant Positive :=
        Positive (Rose.System_Calls.Get_Word (Parameters, 0));
      Result : constant System.Storage_Elements.Storage_Count :=
        Local_Directory_Entry_Size (Parameters.Identifier, Index);
   begin
      Rose.System_Calls.Initialize_Reply (Parameters, Parameters.Reply_Cap);
      Rose.System_Calls.Send_Storage_Offset (Parameters, Result);
   end Handle_Directory_Entry_Size;

   -----------------------
   -- Handle_Find_Entry --
   -----------------------

   procedure Handle_Find_Entry
     (Parameters : in out Rose.Invocation.Invocation_Record)
   is
      Name   : String
        (1 .. Natural (Rose.Invocation.Sent_Buffer_Length (Parameters)))
        with Import, Address => Parameters.Buffer_Address;
      Result : constant Natural :=
        Local_Find_Entry (Parameters.Identifier, Name);
   begin
      Rose.System_Calls.Initialize_Reply (Parameters, Parameters.Reply_Cap);
      Rose.System_Calls.Send_Word (Parameters, Result);
   end Handle_Find_Entry;

   --------------------------
   -- Handle_Get_Directory --
   --------------------------

   procedure Handle_Get_Directory
     (Parameters : in out Rose.Invocation.Invocation_Record)
   is
      Index  : constant Positive :=
        Positive (Rose.System_Calls.Get_Word (Parameters, 0));
      Result : constant Rose.Capabilities.Capability :=
        Local_Get_Directory (Parameters.Identifier, Index);
   begin
      Rose.System_Calls.Initialize_Reply (Parameters, Parameters.Reply_Cap);
      Rose.System_Calls.Send_Cap (Parameters, Result);
   end Handle_Get_Directory;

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

   ------------------------------
   -- Handle_Get_Ordinary_File --
   ------------------------------

   procedure Handle_Get_Ordinary_File
     (Parameters : in out Rose.Invocation.Invocation_Record)
   is
      Index  : constant Positive :=
        Positive (Rose.System_Calls.Get_Word (Parameters, 0));
      Result : constant Rose.Capabilities.Capability :=
        Local_Get_Ordinary_File (Parameters.Identifier, Index);
   begin
      Rose.System_Calls.Initialize_Reply (Parameters, Parameters.Reply_Cap);
      Rose.System_Calls.Send_Cap (Parameters, Result);
   end Handle_Get_Ordinary_File;

   -----------------------
   -- Publish_Interface --
   -----------------------

   procedure Publish_Interface
     (Server_Context        : in out Rose.Server.Server_Context;
      Directory_Entry_Count : Directory_Entry_Count_Handler;
      Directory_Entry_Name  : Directory_Entry_Name_Handler;
      Directory_Entry_Kind  : Directory_Entry_Kind_Handler;
      Directory_Entry_Size  : Directory_Entry_Size_Handler;
      Find_Entry            : Find_Entry_Handler;
      Get_Ordinary_File     : Get_Ordinary_File_Handler;
      Get_Directory         : Get_Directory_Handler)
   is
   begin
      Local_Directory_Entry_Count := Directory_Entry_Count;
      Local_Directory_Entry_Name := Directory_Entry_Name;
      Local_Directory_Entry_Kind := Directory_Entry_Kind;
      Local_Directory_Entry_Size := Directory_Entry_Size;
      Local_Find_Entry := Find_Entry;
      Local_Get_Ordinary_File := Get_Ordinary_File;
      Local_Get_Directory := Get_Directory;
      Directory_Entry_Count_Cap :=
        Rose.Server.Create_Endpoint (Directory_Entry_Count_Endpoint);
      Directory_Entry_Name_Cap :=
        Rose.Server.Create_Endpoint (Directory_Entry_Name_Endpoint);
      Directory_Entry_Kind_Cap :=
        Rose.Server.Create_Endpoint (Directory_Entry_Kind_Endpoint);
      Directory_Entry_Size_Cap :=
        Rose.Server.Create_Endpoint (Directory_Entry_Size_Endpoint);
      Find_Entry_Cap := Rose.Server.Create_Endpoint (Find_Entry_Endpoint);
      Get_Ordinary_File_Cap :=
        Rose.Server.Create_Endpoint (Get_Ordinary_File_Endpoint);
      Get_Directory_Cap :=
        Rose.Server.Create_Endpoint (Get_Directory_Endpoint);
      Published_Cap := Rose.Server.Create_Endpoint (Directory_Interface);
      Rose.Server.Register_Handler
        (Server_Context,
         Directory_Interface,
         Handle_Get_Directory_Interface'Access,
         Owns_Identifier'Access);
      Rose.Server.Register_Handler
        (Server_Context,
         Directory_Entry_Count_Endpoint,
         Handle_Directory_Entry_Count'Access,
         Owns_Identifier'Access);
      Rose.Server.Register_Handler
        (Server_Context,
         Directory_Entry_Name_Endpoint,
         Handle_Directory_Entry_Name'Access,
         Owns_Identifier'Access);
      Rose.Server.Register_Handler
        (Server_Context,
         Directory_Entry_Kind_Endpoint,
         Handle_Directory_Entry_Kind'Access,
         Owns_Identifier'Access);
      Rose.Server.Register_Handler
        (Server_Context,
         Directory_Entry_Size_Endpoint,
         Handle_Directory_Entry_Size'Access,
         Owns_Identifier'Access);
      Rose.Server.Register_Handler
        (Server_Context,
         Find_Entry_Endpoint,
         Handle_Find_Entry'Access,
         Owns_Identifier'Access);
      Rose.Server.Register_Handler
        (Server_Context,
         Get_Ordinary_File_Endpoint,
         Handle_Get_Ordinary_File'Access,
         Owns_Identifier'Access);
      Rose.Server.Register_Handler
        (Server_Context,
         Get_Directory_Endpoint,
         Handle_Get_Directory'Access,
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

end Rose.Interfaces.Directory.Server;
