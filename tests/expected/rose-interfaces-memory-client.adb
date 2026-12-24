with Rose.System_Calls;

package body Rose.Interfaces.Memory.Client is

   use type Rose.Invocation.Invocation_Error;

   Last_Error : Rose.Invocation.Invocation_Error := Rose.Invocation.OK;

   ----------------
   -- Checkpoint --
   ----------------

   procedure Checkpoint
     (Item        : Memory_Client;
      Append_Page : Rose.Capabilities.Capability)
   is
      Params : aliased Rose.Invocation.Invocation_Record;
      use type Rose.Capabilities.Capability;
   begin
      Rose.System_Calls.Initialize_Send (Params, Item.Checkpoint);
      Rose.System_Calls.Send_Cap (Params, Append_Page);
      if Item.Checkpoint = Rose.Capabilities.Null_Capability then
         Params.Control.Flags (Rose.Invocation.Error) := True;
         Params.Control.Error := Rose.Invocation.Invalid_Operation;
      else
         Rose.System_Calls.Invoke_Capability (Params);
      end if;
      Last_Error := Rose.Invocation.OK;
      if Params.Control.Flags (Rose.Invocation.Error) then
         Last_Error := Params.Control.Error;
      end if;
   end Checkpoint;

   -----------
   -- Close --
   -----------

   procedure Close (Client : in out Memory_Client) is
   begin
      Client.Is_Open := False;
      Rose.System_Calls.Delete_Cap (Client.New_Process);
      Rose.System_Calls.Delete_Cap (Client.Register_Process);
      Rose.System_Calls.Delete_Cap (Client.Page_Fault);
      Rose.System_Calls.Delete_Cap (Client.Take_Physical_Memory);
      Rose.System_Calls.Delete_Cap (Client.Checkpoint);
      Rose.System_Calls.Delete_Cap (Client.Interface_Cap);
   end Close;

   ------------------------
   -- Get_Checkpoint_Cap --
   ------------------------

   function Get_Checkpoint_Cap
     (Item : Memory_Client)
      return Rose.Capabilities.Capability
   is (Item.Checkpoint);

   -----------------------
   -- Get_Interface_Cap --
   -----------------------

   function Get_Interface_Cap
     (Item : Memory_Client)
      return Rose.Capabilities.Capability
   is (Item.Interface_Cap);

   --------------------
   -- Get_Last_Error --
   --------------------

   function Get_Last_Error
      return Rose.Invocation.Invocation_Error
   is (Last_Error);

   -------------------------
   -- Get_New_Process_Cap --
   -------------------------

   function Get_New_Process_Cap
     (Item : Memory_Client)
      return Rose.Capabilities.Capability
   is (Item.New_Process);

   ------------------------
   -- Get_Page_Fault_Cap --
   ------------------------

   function Get_Page_Fault_Cap
     (Item : Memory_Client)
      return Rose.Capabilities.Capability
   is (Item.Page_Fault);

   ------------------------------
   -- Get_Register_Process_Cap --
   ------------------------------

   function Get_Register_Process_Cap
     (Item : Memory_Client)
      return Rose.Capabilities.Capability
   is (Item.Register_Process);

   ----------------------------------
   -- Get_Take_Physical_Memory_Cap --
   ----------------------------------

   function Get_Take_Physical_Memory_Cap
     (Item : Memory_Client)
      return Rose.Capabilities.Capability
   is (Item.Take_Physical_Memory);

   ------------------------------
   -- Has_Checkpoint_Operation --
   ------------------------------

   function Has_Checkpoint_Operation
     (Item : Memory_Client)
      return Boolean
   is (Rose.Capabilities."/="
     (Item.Checkpoint,
      Rose.Capabilities.Null_Capability));

   ---------------
   -- Has_Error --
   ---------------

   function Has_Error return Boolean is (Last_Error /= Rose.Invocation.OK);

   -------------------------------
   -- Has_New_Process_Operation --
   -------------------------------

   function Has_New_Process_Operation
     (Item : Memory_Client)
      return Boolean
   is (Rose.Capabilities."/="
     (Item.New_Process,
      Rose.Capabilities.Null_Capability));

   ------------------------------
   -- Has_Page_Fault_Operation --
   ------------------------------

   function Has_Page_Fault_Operation
     (Item : Memory_Client)
      return Boolean
   is (Rose.Capabilities."/="
     (Item.Page_Fault,
      Rose.Capabilities.Null_Capability));

   ------------------------------------
   -- Has_Register_Process_Operation --
   ------------------------------------

   function Has_Register_Process_Operation
     (Item : Memory_Client)
      return Boolean
   is (Rose.Capabilities."/="
     (Item.Register_Process,
      Rose.Capabilities.Null_Capability));

   ----------------------------------------
   -- Has_Take_Physical_Memory_Operation --
   ----------------------------------------

   function Has_Take_Physical_Memory_Operation
     (Item : Memory_Client)
      return Boolean
   is (Rose.Capabilities."/="
     (Item.Take_Physical_Memory,
      Rose.Capabilities.Null_Capability));

   -----------------
   -- New_Process --
   -----------------

   function New_Process
     (Item    : Memory_Client;
      Process : Rose.Interfaces.Kernel_Process.Client.Kernel_Process_Client)
      return Rose.Interfaces.Process.Client.Process_Client
   is
      Params : aliased Rose.Invocation.Invocation_Record;
      use type Rose.Capabilities.Capability;
   begin
      Rose.System_Calls.Initialize_Send (Params, Item.New_Process);
      Rose.System_Calls.Send_Cap
        (Params,
         Rose.Interfaces.Kernel_Process.Client.Get_Interface_Cap (Process));
      Rose.System_Calls.Receive_Caps (Params, 1);
      if Item.New_Process = Rose.Capabilities.Null_Capability then
         Params.Control.Flags (Rose.Invocation.Error) := True;
         Params.Control.Error := Rose.Invocation.Invalid_Operation;
      else
         Rose.System_Calls.Invoke_Capability (Params);
      end if;
      Last_Error := Rose.Invocation.OK;
      if Params.Control.Flags (Rose.Invocation.Error) then
         Last_Error := Params.Control.Error;
      end if;
      declare
         Result : Rose.Interfaces.Process.Client.Process_Client;
      begin
         Rose.Interfaces.Process.Client.Open
           (Result,
            Rose.Invocation.Sent_Cap (Params, 0));
         return Result;
      end;
   end New_Process;

   ----------
   -- Open --
   ----------

   procedure Open
     (Client        : out Memory_Client;
      Interface_Cap : Rose.Capabilities.Capability)
   is
      Params     : aliased Rose.Invocation.Invocation_Record;
      Caps       : Rose.Capabilities.Capability_Array
        (1 .. Subprogram_Count) :=
        (others => Rose.Capabilities.Null_Capability);
      Index      : Natural := 0;
      First      : Natural := Natural'Last;
      Bind_Ids   : constant Rose.System_Calls.Endpoint_Id_Array :=
        (New_Process_Endpoint,
         Register_Process_Endpoint,
         Page_Fault_Endpoint,
         Take_Physical_Memory_Endpoint,
         Checkpoint_Endpoint);
      Bind_Error : Rose.Invocation.Invocation_Error;
   begin
      Client.Is_Open := False;
      Client.Interface_Cap := Interface_Cap;
      Last_Error := Rose.Invocation.OK;
      Rose.System_Calls.Bind
        (Interface_Cap,
         Bind_Ids (1 .. 4),
         Caps (1 .. 4),
         Bind_Error);
      if Bind_Error = Rose.Invocation.OK then
         Rose.System_Calls.Bind
           (Interface_Cap,
            Bind_Ids (5 .. 5),
            Caps (5 .. 5),
            Bind_Error);
      end if;
      if Bind_Error /= Rose.Invocation.OK
        and then Bind_Error /= Rose.Invocation.Invalid_Operation
      then
         Last_Error := Bind_Error;
      end if;
      if Bind_Error = Rose.Invocation.Invalid_Operation then
         for Cap of Caps loop
            if Last_Error = Rose.Invocation.OK
              and then (First > Index
                or else Index - First >= Rose.Invocation.Max_Capabilities)
            then
               First := Index;
               Rose.System_Calls.Initialize_Send (Params, Interface_Cap);
               Rose.System_Calls.Send_Word (Params, Natural (0));
               Rose.System_Calls.Send_Word (Params, First);
               Rose.System_Calls.Send_Word
                 (Params,
                  Natural'Min
                    (Rose.Invocation.Max_Capabilities,
                     Subprogram_Count - First));
               Rose.System_Calls.Receive_Caps
                 (Params,
                  Natural'Min
                    (Rose.Invocation.Max_Capabilities,
                     Subprogram_Count - First));
               Rose.System_Calls.Invoke_Capability (Params);
               if Params.Control.Flags (Rose.Invocation.Error) then
                  Last_Error := Params.Control.Error;
               end if;
            end if;
            if Last_Error = Rose.Invocation.OK then
               Cap :=
                 Rose.Invocation.Sent_Cap
                   (Params,
                    Rose.Invocation.Capability_Index (Index - First));
            end if;
            Index := Index + 1;
         end loop;
      end if;
      Client.New_Process := Caps (New_Process_Index + 1);
      Client.Register_Process := Caps (Register_Process_Index + 1);
      Client.Page_Fault := Caps (Page_Fault_Index + 1);
      Client.Take_Physical_Memory := Caps (Take_Physical_Memory_Index + 1);
      Client.Checkpoint := Caps (Checkpoint_Index + 1);
      Client.Is_Open := Last_Error = Rose.Invocation.OK;
   end Open;

   ------------------
   -- Open_Cap_Set --
   ------------------

   procedure Open_Cap_Set
     (Client               : out Memory_Client;
      New_Process          : Rose.Capabilities.Capability;
      Register_Process     : Rose.Capabilities.Capability;
      Page_Fault           : Rose.Capabilities.Capability;
      Take_Physical_Memory : Rose.Capabilities.Capability;
      Checkpoint           : Rose.Capabilities.Capability)
   is
   begin
      Client.Interface_Cap := Rose.Capabilities.Null_Capability;
      Client.New_Process := New_Process;
      Client.Register_Process := Register_Process;
      Client.Page_Fault := Page_Fault;
      Client.Take_Physical_Memory := Take_Physical_Memory;
      Client.Checkpoint := Checkpoint;
      Client.Is_Open := True;
   end Open_Cap_Set;

   ----------------
   -- Page_Fault --
   ----------------

   procedure Page_Fault
     (Item            : Memory_Client;
      Faulting_Object : Rose.Objects.Object_Id;
      Virtual_Page    : Rose.Words.Word;
      Physical_Page   : Rose.Words.Word;
      Action          : Rose.Interfaces.Memory.Page_Access_Type)
   is
      Params : aliased Rose.Invocation.Invocation_Record;
      use type Rose.Capabilities.Capability;
   begin
      Rose.System_Calls.Initialize_Send (Params, Item.Page_Fault);
      Rose.System_Calls.Send_Object_Id (Params, Faulting_Object);
      Rose.System_Calls.Send_Word (Params, Virtual_Page);
      Rose.System_Calls.Send_Word (Params, Physical_Page);
      Rose.System_Calls.Send_Word
        (Params,
         Natural (Rose.Interfaces.Memory.Page_Access_Type'Pos (Action)));
      if Item.Page_Fault = Rose.Capabilities.Null_Capability then
         Params.Control.Flags (Rose.Invocation.Error) := True;
         Params.Control.Error := Rose.Invocation.Invalid_Operation;
      else
         Rose.System_Calls.Invoke_Capability (Params);
      end if;
      Last_Error := Rose.Invocation.OK;
      if Params.Control.Flags (Rose.Invocation.Error) then
         Last_Error := Params.Control.Error;
      end if;
   end Page_Fault;

   ----------------------
   -- Register_Process --
   ----------------------

   procedure Register_Process
     (Item        : Memory_Client;
      Process     : Rose.Interfaces.Process.Client.Process_Client;
      Exec_Base   : Rose.Words.Word;
      Exec_Bound  : Rose.Words.Word;
      Text_Base   : Rose.Words.Word;
      Text_Bound  : Rose.Words.Word;
      Data_Base   : Rose.Words.Word;
      Data_Bound  : Rose.Words.Word;
      Stack_Base  : Rose.Words.Word;
      Stack_Bound : Rose.Words.Word;
      Environment : System.Storage_Elements.Storage_Array)
   is
      Params : aliased Rose.Invocation.Invocation_Record;
      use type Rose.Capabilities.Capability;
   begin
      Rose.System_Calls.Initialize_Send (Params, Item.Register_Process);
      Rose.System_Calls.Send_Cap
        (Params,
         Rose.Interfaces.Process.Client.Get_Interface_Cap (Process));
      Rose.System_Calls.Send_Word (Params, Exec_Base);
      Rose.System_Calls.Send_Word (Params, Exec_Bound);
      Rose.System_Calls.Send_Word (Params, Text_Base);
      Rose.System_Calls.Send_Word (Params, Text_Bound);
      Rose.System_Calls.Send_Word (Params, Data_Base);
      Rose.System_Calls.Send_Word (Params, Data_Bound);
      Rose.System_Calls.Send_Word (Params, Stack_Base);
      Rose.System_Calls.Send_Word (Params, Stack_Bound);
      Rose.System_Calls.Send_Storage_Array (Params, Environment, False);
      if Item.Register_Process = Rose.Capabilities.Null_Capability then
         Params.Control.Flags (Rose.Invocation.Error) := True;
         Params.Control.Error := Rose.Invocation.Invalid_Operation;
      else
         Rose.System_Calls.Invoke_Capability (Params);
      end if;
      Last_Error := Rose.Invocation.OK;
      if Params.Control.Flags (Rose.Invocation.Error) then
         Last_Error := Params.Control.Error;
      end if;
   end Register_Process;

   --------------------------
   -- Take_Physical_Memory --
   --------------------------

   procedure Take_Physical_Memory
     (Item   : Memory_Client;
      Size   : Rose.Words.Word;
      Start  : out Rose.Words.Word;
      Amount : out Rose.Words.Word)
   is
      Params : aliased Rose.Invocation.Invocation_Record;
      use type Rose.Capabilities.Capability;
   begin
      Rose.System_Calls.Initialize_Send (Params, Item.Take_Physical_Memory);
      Rose.System_Calls.Send_Word (Params, Size);
      Rose.System_Calls.Receive_Words (Params, 2);
      if Item.Take_Physical_Memory = Rose.Capabilities.Null_Capability then
         Params.Control.Flags (Rose.Invocation.Error) := True;
         Params.Control.Error := Rose.Invocation.Invalid_Operation;
      else
         Rose.System_Calls.Invoke_Capability (Params);
      end if;
      Last_Error := Rose.Invocation.OK;
      if Params.Control.Flags (Rose.Invocation.Error) then
         Last_Error := Params.Control.Error;
      end if;
      Start := Rose.System_Calls.Get_Word (Params, 0);
      Amount := Rose.System_Calls.Get_Word (Params, 1);
   end Take_Physical_Memory;

end Rose.Interfaces.Memory.Client;
