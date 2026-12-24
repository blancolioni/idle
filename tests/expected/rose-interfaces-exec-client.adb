with Rose.System_Calls;

package body Rose.Interfaces.Exec.Client is

   use type Rose.Invocation.Invocation_Error;

   Last_Error : Rose.Invocation.Invocation_Error := Rose.Invocation.OK;

   -----------
   -- Close --
   -----------

   procedure Close (Client : in out Exec_Client) is
   begin
      Client.Is_Open := False;
      Rose.System_Calls.Delete_Cap (Client.Launch);
      Rose.System_Calls.Delete_Cap (Client.Launch_Command);
      Rose.System_Calls.Delete_Cap (Client.Metadata);
      Rose.System_Calls.Delete_Cap (Client.Install);
      Rose.System_Calls.Delete_Cap (Client.Set_Standard_Output);
      Rose.System_Calls.Delete_Cap (Client.Interface_Cap);
   end Close;

   ---------------------
   -- Get_Install_Cap --
   ---------------------

   function Get_Install_Cap
     (Item : Exec_Client)
      return Rose.Capabilities.Capability
   is (Item.Install);

   -----------------------
   -- Get_Interface_Cap --
   -----------------------

   function Get_Interface_Cap
     (Item : Exec_Client)
      return Rose.Capabilities.Capability
   is (Item.Interface_Cap);

   --------------------
   -- Get_Last_Error --
   --------------------

   function Get_Last_Error
      return Rose.Invocation.Invocation_Error
   is (Last_Error);

   --------------------
   -- Get_Launch_Cap --
   --------------------

   function Get_Launch_Cap
     (Item : Exec_Client)
      return Rose.Capabilities.Capability
   is (Item.Launch);

   ----------------------------
   -- Get_Launch_Command_Cap --
   ----------------------------

   function Get_Launch_Command_Cap
     (Item : Exec_Client)
      return Rose.Capabilities.Capability
   is (Item.Launch_Command);

   ----------------------
   -- Get_Metadata_Cap --
   ----------------------

   function Get_Metadata_Cap
     (Item : Exec_Client)
      return Rose.Capabilities.Capability
   is (Item.Metadata);

   ---------------------------------
   -- Get_Set_Standard_Output_Cap --
   ---------------------------------

   function Get_Set_Standard_Output_Cap
     (Item : Exec_Client)
      return Rose.Capabilities.Capability
   is (Item.Set_Standard_Output);

   ---------------
   -- Has_Error --
   ---------------

   function Has_Error return Boolean is (Last_Error /= Rose.Invocation.OK);

   ---------------------------
   -- Has_Install_Operation --
   ---------------------------

   function Has_Install_Operation
     (Item : Exec_Client)
      return Boolean
   is (Rose.Capabilities."/="
     (Item.Install,
      Rose.Capabilities.Null_Capability));

   ----------------------------------
   -- Has_Launch_Command_Operation --
   ----------------------------------

   function Has_Launch_Command_Operation
     (Item : Exec_Client)
      return Boolean
   is (Rose.Capabilities."/="
     (Item.Launch_Command,
      Rose.Capabilities.Null_Capability));

   --------------------------
   -- Has_Launch_Operation --
   --------------------------

   function Has_Launch_Operation
     (Item : Exec_Client)
      return Boolean
   is (Rose.Capabilities."/="
     (Item.Launch,
      Rose.Capabilities.Null_Capability));

   ----------------------------
   -- Has_Metadata_Operation --
   ----------------------------

   function Has_Metadata_Operation
     (Item : Exec_Client)
      return Boolean
   is (Rose.Capabilities."/="
     (Item.Metadata,
      Rose.Capabilities.Null_Capability));

   ---------------------------------------
   -- Has_Set_Standard_Output_Operation --
   ---------------------------------------

   function Has_Set_Standard_Output_Operation
     (Item : Exec_Client)
      return Boolean
   is (Rose.Capabilities."/="
     (Item.Set_Standard_Output,
      Rose.Capabilities.Null_Capability));

   -------------
   -- Install --
   -------------

   function Install
     (Item         : Exec_Client;
      Executable   : Rose.Interfaces.Stream_Reader.Client.Stream_Reader_Client;
      Name         : String;
      Install_Caps : Rose.Capabilities.Capability)
      return Rose.Interfaces.Launch.Client.Launch_Client
   is
      Params : aliased Rose.Invocation.Invocation_Record;
      use type Rose.Capabilities.Capability;
   begin
      Rose.System_Calls.Initialize_Send (Params, Item.Install);
      Rose.System_Calls.Send_Cap
        (Params,
         Rose.Interfaces.Stream_Reader.Client.Get_Interface_Cap (Executable));
      Rose.System_Calls.Send_Text (Params, Name);
      Rose.System_Calls.Send_Cap (Params, Install_Caps);
      Rose.System_Calls.Receive_Caps (Params, 1);
      if Item.Install = Rose.Capabilities.Null_Capability then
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
         Result : Rose.Interfaces.Launch.Client.Launch_Client;
      begin
         Rose.Interfaces.Launch.Client.Open
           (Result,
            Rose.Invocation.Sent_Cap (Params, 0));
         return Result;
      end;
   end Install;

   ------------
   -- Launch --
   ------------

   function Launch
     (Item        : Exec_Client;
      Environment : System.Storage_Elements.Storage_Array)
      return Rose.Interfaces.Process.Client.Process_Client
   is
      Params : aliased Rose.Invocation.Invocation_Record;
      use type Rose.Capabilities.Capability;
   begin
      Rose.System_Calls.Initialize_Send (Params, Item.Launch);
      Rose.System_Calls.Send_Storage_Array (Params, Environment, False);
      Rose.System_Calls.Receive_Caps (Params, 1);
      if Item.Launch = Rose.Capabilities.Null_Capability then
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
   end Launch;

   --------------------
   -- Launch_Command --
   --------------------

   function Launch_Command
     (Item : Exec_Client)
      return Rose.Capabilities.Capability
   is
      Params : aliased Rose.Invocation.Invocation_Record;
      use type Rose.Capabilities.Capability;
   begin
      Rose.System_Calls.Initialize_Send (Params, Item.Launch_Command);
      Rose.System_Calls.Receive_Caps (Params, 1);
      if Item.Launch_Command = Rose.Capabilities.Null_Capability then
         Params.Control.Flags (Rose.Invocation.Error) := True;
         Params.Control.Error := Rose.Invocation.Invalid_Operation;
      else
         Rose.System_Calls.Invoke_Capability (Params);
      end if;
      Last_Error := Rose.Invocation.OK;
      if Params.Control.Flags (Rose.Invocation.Error) then
         Last_Error := Params.Control.Error;
      end if;
      return Rose.Invocation.Sent_Cap (Params, 0);
   end Launch_Command;

   --------------
   -- Metadata --
   --------------

   procedure Metadata
     (Item   : Exec_Client;
      Result : out String;
      Last   : out Natural)
   is
      Params : aliased Rose.Invocation.Invocation_Record;
      use type Rose.Capabilities.Capability;
   begin
      Rose.System_Calls.Initialize_Send (Params, Item.Metadata);
      Rose.System_Calls.Receive_Words (Params, 1);
      Rose.System_Calls.Receive_Buffer (Params);
      if Item.Metadata = Rose.Capabilities.Null_Capability then
         Params.Control.Flags (Rose.Invocation.Error) := True;
         Params.Control.Error := Rose.Invocation.Invalid_Operation;
      else
         Rose.System_Calls.Invoke_Capability (Params);
      end if;
      Last_Error := Rose.Invocation.OK;
      if Params.Control.Flags (Rose.Invocation.Error) then
         Last_Error := Params.Control.Error;
      end if;
      Rose.System_Calls.Copy_Text
        (Params,
         Natural (Rose.System_Calls.Get_Word_32 (Params, 0)),
         Result,
         Last);
   end Metadata;

   ----------
   -- Open --
   ----------

   procedure Open
     (Client        : out Exec_Client;
      Interface_Cap : Rose.Capabilities.Capability)
   is
      Params     : aliased Rose.Invocation.Invocation_Record;
      Caps       : Rose.Capabilities.Capability_Array
        (1 .. Subprogram_Count) :=
        (others => Rose.Capabilities.Null_Capability);
      Index      : Natural := 0;
      First      : Natural := Natural'Last;
      Bind_Ids   : constant Rose.System_Calls.Endpoint_Id_Array :=
        (Launch_Endpoint,
         Launch_Command_Endpoint,
         Metadata_Endpoint,
         Install_Endpoint,
         Set_Standard_Output_Endpoint);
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
      Client.Launch := Caps (Launch_Index + 1);
      Client.Launch_Command := Caps (Launch_Command_Index + 1);
      Client.Metadata := Caps (Metadata_Index + 1);
      Client.Install := Caps (Install_Index + 1);
      Client.Set_Standard_Output := Caps (Set_Standard_Output_Index + 1);
      Client.Is_Open := Last_Error = Rose.Invocation.OK;
   end Open;

   ------------------
   -- Open_Cap_Set --
   ------------------

   procedure Open_Cap_Set
     (Client              : out Exec_Client;
      Launch              : Rose.Capabilities.Capability;
      Launch_Command      : Rose.Capabilities.Capability;
      Metadata            : Rose.Capabilities.Capability;
      Install             : Rose.Capabilities.Capability;
      Set_Standard_Output : Rose.Capabilities.Capability)
   is
   begin
      Client.Interface_Cap := Rose.Capabilities.Null_Capability;
      Client.Launch := Launch;
      Client.Launch_Command := Launch_Command;
      Client.Metadata := Metadata;
      Client.Install := Install;
      Client.Set_Standard_Output := Set_Standard_Output;
      Client.Is_Open := True;
   end Open_Cap_Set;

   -------------------------
   -- Set_Standard_Output --
   -------------------------

   procedure Set_Standard_Output
     (Item   : Exec_Client;
      Output : Rose.Interfaces.Stream_Writer.Client.Stream_Writer_Client)
   is
      Params : aliased Rose.Invocation.Invocation_Record;
      use type Rose.Capabilities.Capability;
   begin
      Rose.System_Calls.Initialize_Send (Params, Item.Set_Standard_Output);
      Rose.System_Calls.Send_Cap
        (Params,
         Rose.Interfaces.Stream_Writer.Client.Get_Interface_Cap (Output));
      if Item.Set_Standard_Output = Rose.Capabilities.Null_Capability then
         Params.Control.Flags (Rose.Invocation.Error) := True;
         Params.Control.Error := Rose.Invocation.Invalid_Operation;
      else
         Rose.System_Calls.Invoke_Capability (Params);
      end if;
      Last_Error := Rose.Invocation.OK;
      if Params.Control.Flags (Rose.Invocation.Error) then
         Last_Error := Params.Control.Error;
      end if;
   end Set_Standard_Output;

end Rose.Interfaces.Exec.Client;
