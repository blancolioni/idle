with Rose.Interfaces.Objects;
with Rose.Invocation;
with Rose.System_Calls;
with Rose.System_Calls.Reasons;
with Rose.Words;

package body Rose.Interfaces.Block_Device.Client is

   use type Rose.Invocation.Invocation_Error;

   procedure Load (Item : in out Block_Device_Client);

   ----------------------
   -- Block_Device_Cap --
   ----------------------

   overriding function Block_Device_Cap
     (Item : in out Block_Device_Client)
      return Rose.Capabilities.Capability
   is (Item.Interface_Cap);

   -----------
   -- Close --
   -----------

   procedure Close (Client : in out Block_Device_Client) is
   begin
      if Client.Is_Open then
         Rose.System_Calls.Delete_Cap (Client.Get_Parameters);
         Rose.System_Calls.Delete_Cap (Client.Read_Blocks);
         Rose.System_Calls.Delete_Cap (Client.Write_Blocks);
      end if;
      Client.Is_Open := False;
      Rose.System_Calls.Delete_Cap (Client.Interface_Cap);
   end Close;

   --------------
   -- From_Cap --
   --------------

   function From_Cap
     (Cap : Rose.Capabilities.Capability)
      return Block_Device_Client
   is (Block_Device_Client'(Interface_Cap => Cap, others => <>));

   ----------------------------
   -- Get_Get_Parameters_Cap --
   ----------------------------

   function Get_Get_Parameters_Cap
     (Item : in out Block_Device_Client)
      return Rose.Capabilities.Capability
   is
   begin
      if not Item.Is_Open then
         Load (Item);
      end if;
      return Item.Get_Parameters;
   end Get_Get_Parameters_Cap;

   -----------------------
   -- Get_Interface_Cap --
   -----------------------

   function Get_Interface_Cap
     (Item : Block_Device_Client)
      return Rose.Capabilities.Capability
   is (Item.Interface_Cap);

   --------------------
   -- Get_Parameters --
   --------------------

   overriding procedure Get_Parameters
     (Item        : in out Block_Device_Client;
      Block_Count : out Rose.Interfaces.Block_Device.Block_Address_Type;
      Block_Size  : out Rose.Interfaces.Block_Device.Block_Size_Type)
   is
      Params : aliased Rose.Invocation.Invocation_Record;
      use type Rose.Capabilities.Capability;
   begin
      if not Item.Is_Open then
         Load (Item);
      end if;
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
      if Params.Control.Flags (Rose.Invocation.Error)
        and then Params.Control.Error = Rose.Invocation.Interrupted
      then
         raise Rose.Interfaces.Objects.Interrupted
           with "Block_Device.Get_Parameters";
      end if;
      if Params.Control.Flags (Rose.Invocation.Error) then
         raise Rose.Interfaces.Objects.Invocation_Error
           with Rose.System_Calls.Reasons.Failure_Message
             ("Block_Device.Get_Parameters",
              Params);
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
     (Item : in out Block_Device_Client)
      return Rose.Capabilities.Capability
   is
   begin
      if not Item.Is_Open then
         Load (Item);
      end if;
      return Item.Read_Blocks;
   end Get_Read_Blocks_Cap;

   --------------------------
   -- Get_Write_Blocks_Cap --
   --------------------------

   function Get_Write_Blocks_Cap
     (Item : in out Block_Device_Client)
      return Rose.Capabilities.Capability
   is
   begin
      if not Item.Is_Open then
         Load (Item);
      end if;
      return Item.Write_Blocks;
   end Get_Write_Blocks_Cap;

   ----------------------------------
   -- Has_Get_Parameters_Operation --
   ----------------------------------

   function Has_Get_Parameters_Operation
     (Item : in out Block_Device_Client)
      return Boolean
   is
   begin
      if not Item.Is_Open then
         Load (Item);
      end if;
      return Rose.Capabilities."/="
        (Item.Get_Parameters,
         Rose.Capabilities.Null_Capability);
   end Has_Get_Parameters_Operation;

   -------------------------------
   -- Has_Read_Blocks_Operation --
   -------------------------------

   function Has_Read_Blocks_Operation
     (Item : in out Block_Device_Client)
      return Boolean
   is
   begin
      if not Item.Is_Open then
         Load (Item);
      end if;
      return Rose.Capabilities."/="
        (Item.Read_Blocks,
         Rose.Capabilities.Null_Capability);
   end Has_Read_Blocks_Operation;

   --------------------------------
   -- Has_Write_Blocks_Operation --
   --------------------------------

   function Has_Write_Blocks_Operation
     (Item : in out Block_Device_Client)
      return Boolean
   is
   begin
      if not Item.Is_Open then
         Load (Item);
      end if;
      return Rose.Capabilities."/="
        (Item.Write_Blocks,
         Rose.Capabilities.Null_Capability);
   end Has_Write_Blocks_Operation;

   ----------
   -- Load --
   ----------

   procedure Load (Item : in out Block_Device_Client) is
      Params     : aliased Rose.Invocation.Invocation_Record;
      Caps       : Rose.Capabilities.Capability_Array (1 .. Subprogram_Count);
      Index      : Natural := 0;
      First      : Natural := Natural'Last;
      Bind_Ids   : constant Rose.System_Calls.Endpoint_Id_Array :=
        (Get_Parameters_Endpoint,
         Read_Blocks_Endpoint,
         Write_Blocks_Endpoint);
      Bind_Error : Rose.Invocation.Invocation_Error;
   begin
      Rose.System_Calls.Bind
        (Item.Interface_Cap,
         Bind_Ids (1 .. 3),
         Caps (1 .. 3),
         Bind_Error);
      if Bind_Error /= Rose.Invocation.OK
        and then Bind_Error /= Rose.Invocation.Invalid_Operation
      then
         raise Rose.Interfaces.Objects.Invocation_Error
           with "Block_Device.Open";
      end if;
      if Bind_Error = Rose.Invocation.Invalid_Operation then
         for Cap of Caps loop
            if First > Index
              or else Index - First >= Rose.Invocation.Max_Capabilities
            then
               First := Index;
               Rose.System_Calls.Initialize_Send (Params, Item.Interface_Cap);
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
               if Params.Control.Flags (Rose.Invocation.Error)
                 and then Params.Control.Error = Rose.Invocation.Interrupted
               then
                  raise Rose.Interfaces.Objects.Interrupted
                    with "Block_Device.Open";
               end if;
               if Params.Control.Flags (Rose.Invocation.Error) then
                  raise Rose.Interfaces.Objects.Invocation_Error
                    with Rose.System_Calls.Reasons.Failure_Message
                      ("Block_Device.Open",
                       Params);
               end if;
            end if;
            Cap :=
              Rose.Invocation.Sent_Cap
                (Params,
                 Rose.Invocation.Capability_Index (Index - First));
            Index := Index + 1;
         end loop;
      end if;
      Item.Get_Parameters := Caps (Get_Parameters_Index + 1);
      Item.Read_Blocks := Caps (Read_Blocks_Index + 1);
      Item.Write_Blocks := Caps (Write_Blocks_Index + 1);
      Item.Is_Open := True;
   end Load;

   ----------
   -- Open --
   ----------

   procedure Open
     (Client        : out Block_Device_Client;
      Interface_Cap : Rose.Capabilities.Capability)
   is
   begin
      Client.Is_Open := False;
      Client.Interface_Cap := Interface_Cap;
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

   overriding procedure Read_Blocks
     (Item   : in out Block_Device_Client;
      Start  : Rose.Interfaces.Block_Device.Block_Address_Type;
      Count  : Natural;
      Blocks : out System.Storage_Elements.Storage_Array)
   is
      Params : aliased Rose.Invocation.Invocation_Record;
      use type Rose.Capabilities.Capability;
   begin
      if not Item.Is_Open then
         Load (Item);
      end if;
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
      if Params.Control.Flags (Rose.Invocation.Error)
        and then Params.Control.Error = Rose.Invocation.Interrupted
      then
         raise Rose.Interfaces.Objects.Interrupted
           with "Block_Device.Read_Blocks";
      end if;
      if Params.Control.Flags (Rose.Invocation.Error) then
         raise Rose.Interfaces.Objects.Invocation_Error
           with Rose.System_Calls.Reasons.Failure_Message
             ("Block_Device.Read_Blocks",
              Params);
      end if;
      Rose.System_Calls.Copy_Received_Buffer (Blocks'Length, Blocks'Address);
   end Read_Blocks;

   ------------------
   -- Write_Blocks --
   ------------------

   overriding procedure Write_Blocks
     (Item   : in out Block_Device_Client;
      Start  : Rose.Interfaces.Block_Device.Block_Address_Type;
      Count  : Natural;
      Blocks : System.Storage_Elements.Storage_Array)
   is
      Params : aliased Rose.Invocation.Invocation_Record;
      use type Rose.Capabilities.Capability;
   begin
      if not Item.Is_Open then
         Load (Item);
      end if;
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
      if Params.Control.Flags (Rose.Invocation.Error)
        and then Params.Control.Error = Rose.Invocation.Interrupted
      then
         raise Rose.Interfaces.Objects.Interrupted
           with "Block_Device.Write_Blocks";
      end if;
      if Params.Control.Flags (Rose.Invocation.Error) then
         raise Rose.Interfaces.Objects.Invocation_Error
           with Rose.System_Calls.Reasons.Failure_Message
             ("Block_Device.Write_Blocks",
              Params);
      end if;
   end Write_Blocks;

end Rose.Interfaces.Block_Device.Client;
