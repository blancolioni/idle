with Rose.System_Calls;
with Rose.Words;

package body Rose.Interfaces.Block_Device.Client is

   use type Rose.Invocation.Invocation_Error;

   Last_Error : Rose.Invocation.Invocation_Error := Rose.Invocation.OK;

   -----------
   -- Close --
   -----------

   procedure Close (Client : in out Block_Device_Client) is
   begin
      Client.Is_Open := False;
      Rose.System_Calls.Delete_Cap (Client.Get_Parameters);
      Rose.System_Calls.Delete_Cap (Client.Read_Blocks);
      Rose.System_Calls.Delete_Cap (Client.Write_Blocks);
      Rose.System_Calls.Delete_Cap (Client.Interface_Cap);
   end Close;

   ----------------------------
   -- Get_Get_Parameters_Cap --
   ----------------------------

   function Get_Get_Parameters_Cap
     (Item : Block_Device_Client)
      return Rose.Capabilities.Capability
   is (Item.Get_Parameters);

   -----------------------
   -- Get_Interface_Cap --
   -----------------------

   function Get_Interface_Cap
     (Item : Block_Device_Client)
      return Rose.Capabilities.Capability
   is (Item.Interface_Cap);

   --------------------
   -- Get_Last_Error --
   --------------------

   function Get_Last_Error
      return Rose.Invocation.Invocation_Error
   is (Last_Error);

   --------------------
   -- Get_Parameters --
   --------------------

   procedure Get_Parameters
     (Item        : Block_Device_Client;
      Block_Count : out Rose.Interfaces.Block_Device.Block_Address_Type;
      Block_Size  : out Rose.Interfaces.Block_Device.Block_Size_Type)
   is
      Params : aliased Rose.Invocation.Invocation_Record;
      use type Rose.Capabilities.Capability;
   begin
      Rose.System_Calls.Initialize_Send (Params, Item.Get_Parameters);
      Rose.System_Calls.Receive_Words
        (Params,
         1 + Rose.Invocation.Word_64_Words);
      if Item.Get_Parameters = Rose.Capabilities.Null_Capability then
         Params.Control.Flags (Rose.Invocation.Error) := True;
         Params.Control.Error := Rose.Invocation.Invalid_Operation;
      else
         Rose.System_Calls.Invoke_Capability (Params);
      end if;
      Last_Error := Rose.Invocation.OK;
      if Params.Control.Flags (Rose.Invocation.Error) then
         Last_Error := Params.Control.Error;
      end if;
      Block_Count :=
        Rose.Interfaces.Block_Device.Block_Address_Type
          (Rose.System_Calls.Get_Word_64 (Params, 0));
      Block_Size :=
        Rose.Interfaces.Block_Device.Block_Size_Type
          (Rose.System_Calls.Get_Word (Params, Rose.Invocation.Word_64_Words));
   end Get_Parameters;

   -------------------------
   -- Get_Read_Blocks_Cap --
   -------------------------

   function Get_Read_Blocks_Cap
     (Item : Block_Device_Client)
      return Rose.Capabilities.Capability
   is (Item.Read_Blocks);

   --------------------------
   -- Get_Write_Blocks_Cap --
   --------------------------

   function Get_Write_Blocks_Cap
     (Item : Block_Device_Client)
      return Rose.Capabilities.Capability
   is (Item.Write_Blocks);

   ---------------
   -- Has_Error --
   ---------------

   function Has_Error return Boolean is (Last_Error /= Rose.Invocation.OK);

   ----------------------------------
   -- Has_Get_Parameters_Operation --
   ----------------------------------

   function Has_Get_Parameters_Operation
     (Item : Block_Device_Client)
      return Boolean
   is (Rose.Capabilities."/="
     (Item.Get_Parameters,
      Rose.Capabilities.Null_Capability));

   -------------------------------
   -- Has_Read_Blocks_Operation --
   -------------------------------

   function Has_Read_Blocks_Operation
     (Item : Block_Device_Client)
      return Boolean
   is (Rose.Capabilities."/="
     (Item.Read_Blocks,
      Rose.Capabilities.Null_Capability));

   --------------------------------
   -- Has_Write_Blocks_Operation --
   --------------------------------

   function Has_Write_Blocks_Operation
     (Item : Block_Device_Client)
      return Boolean
   is (Rose.Capabilities."/="
     (Item.Write_Blocks,
      Rose.Capabilities.Null_Capability));

   ----------
   -- Open --
   ----------

   procedure Open
     (Client        : out Block_Device_Client;
      Interface_Cap : Rose.Capabilities.Capability)
   is
      Params     : aliased Rose.Invocation.Invocation_Record;
      Caps       : Rose.Capabilities.Capability_Array
        (1 .. Subprogram_Count) :=
        (others => Rose.Capabilities.Null_Capability);
      Index      : Natural := 0;
      First      : Natural := Natural'Last;
      Bind_Ids   : constant Rose.System_Calls.Endpoint_Id_Array :=
        (Get_Parameters_Endpoint,
         Read_Blocks_Endpoint,
         Write_Blocks_Endpoint);
      Bind_Error : Rose.Invocation.Invocation_Error;
   begin
      Client.Is_Open := False;
      Client.Interface_Cap := Interface_Cap;
      Last_Error := Rose.Invocation.OK;
      Rose.System_Calls.Bind
        (Interface_Cap,
         Bind_Ids (1 .. 3),
         Caps (1 .. 3),
         Bind_Error);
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
      Client.Get_Parameters := Caps (Get_Parameters_Index + 1);
      Client.Read_Blocks := Caps (Read_Blocks_Index + 1);
      Client.Write_Blocks := Caps (Write_Blocks_Index + 1);
      Client.Is_Open := Last_Error = Rose.Invocation.OK;
   end Open;

   ------------------
   -- Open_Cap_Set --
   ------------------

   procedure Open_Cap_Set
     (Client         : out Block_Device_Client;
      Get_Parameters : Rose.Capabilities.Capability;
      Read_Blocks    : Rose.Capabilities.Capability;
      Write_Blocks   : Rose.Capabilities.Capability)
   is
   begin
      Client.Interface_Cap := Rose.Capabilities.Null_Capability;
      Client.Get_Parameters := Get_Parameters;
      Client.Read_Blocks := Read_Blocks;
      Client.Write_Blocks := Write_Blocks;
      Client.Is_Open := True;
   end Open_Cap_Set;

   -----------------
   -- Read_Blocks --
   -----------------

   procedure Read_Blocks
     (Item   : Block_Device_Client;
      Start  : Rose.Interfaces.Block_Device.Block_Address_Type;
      Count  : Natural;
      Blocks : out System.Storage_Elements.Storage_Array)
   is
      Params : aliased Rose.Invocation.Invocation_Record;
      use type Rose.Capabilities.Capability;
   begin
      Rose.System_Calls.Initialize_Send (Params, Item.Read_Blocks);
      Rose.System_Calls.Send_Word (Params, Rose.Words.Word_64 (Start));
      Rose.System_Calls.Send_Word (Params, Count);
      Rose.System_Calls.Receive_Buffer (Params, Blocks'Length);
      if Item.Read_Blocks = Rose.Capabilities.Null_Capability then
         Params.Control.Flags (Rose.Invocation.Error) := True;
         Params.Control.Error := Rose.Invocation.Invalid_Operation;
      else
         Rose.System_Calls.Invoke_Capability (Params);
      end if;
      Last_Error := Rose.Invocation.OK;
      if Params.Control.Flags (Rose.Invocation.Error) then
         Last_Error := Params.Control.Error;
      end if;
      Rose.System_Calls.Copy_Received_Buffer (Blocks'Length, Blocks'Address);
   end Read_Blocks;

   ------------------
   -- Write_Blocks --
   ------------------

   procedure Write_Blocks
     (Item   : Block_Device_Client;
      Start  : Rose.Interfaces.Block_Device.Block_Address_Type;
      Count  : Natural;
      Blocks : System.Storage_Elements.Storage_Array)
   is
      Params : aliased Rose.Invocation.Invocation_Record;
      use type Rose.Capabilities.Capability;
   begin
      Rose.System_Calls.Initialize_Send (Params, Item.Write_Blocks);
      Rose.System_Calls.Send_Word (Params, Rose.Words.Word_64 (Start));
      Rose.System_Calls.Send_Word (Params, Count);
      Rose.System_Calls.Send_Storage_Array (Params, Blocks, False);
      if Item.Write_Blocks = Rose.Capabilities.Null_Capability then
         Params.Control.Flags (Rose.Invocation.Error) := True;
         Params.Control.Error := Rose.Invocation.Invalid_Operation;
      else
         Rose.System_Calls.Invoke_Capability (Params);
      end if;
      Last_Error := Rose.Invocation.OK;
      if Params.Control.Flags (Rose.Invocation.Error) then
         Last_Error := Params.Control.Error;
      end if;
   end Write_Blocks;

end Rose.Interfaces.Block_Device.Client;
