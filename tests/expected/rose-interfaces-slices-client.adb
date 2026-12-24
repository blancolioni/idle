with Rose.System_Calls;

package body Rose.Interfaces.Slices.Client is

   use type Rose.Invocation.Invocation_Error;

   Last_Error : Rose.Invocation.Invocation_Error := Rose.Invocation.OK;

   -----------
   -- Close --
   -----------

   procedure Close (Client : in out Slices_Client) is
   begin
      Client.Is_Open := False;
      Rose.System_Calls.Delete_Cap (Client.Read);
      Rose.System_Calls.Delete_Cap (Client.Read_Storage);
      Rose.System_Calls.Delete_Cap (Client.Read_Count);
      Rose.System_Calls.Delete_Cap (Client.Position);
      Rose.System_Calls.Delete_Cap (Client.Interface_Cap);
   end Close;

   -----------------------
   -- Get_Interface_Cap --
   -----------------------

   function Get_Interface_Cap
     (Item : Slices_Client)
      return Rose.Capabilities.Capability
   is (Item.Interface_Cap);

   --------------------
   -- Get_Last_Error --
   --------------------

   function Get_Last_Error
      return Rose.Invocation.Invocation_Error
   is (Last_Error);

   ----------------------
   -- Get_Position_Cap --
   ----------------------

   function Get_Position_Cap
     (Item : Slices_Client)
      return Rose.Capabilities.Capability
   is (Item.Position);

   ------------------
   -- Get_Read_Cap --
   ------------------

   function Get_Read_Cap
     (Item : Slices_Client)
      return Rose.Capabilities.Capability
   is (Item.Read);

   ------------------------
   -- Get_Read_Count_Cap --
   ------------------------

   function Get_Read_Count_Cap
     (Item : Slices_Client)
      return Rose.Capabilities.Capability
   is (Item.Read_Count);

   --------------------------
   -- Get_Read_Storage_Cap --
   --------------------------

   function Get_Read_Storage_Cap
     (Item : Slices_Client)
      return Rose.Capabilities.Capability
   is (Item.Read_Storage);

   ---------------
   -- Has_Error --
   ---------------

   function Has_Error return Boolean is (Last_Error /= Rose.Invocation.OK);

   ----------------------------
   -- Has_Position_Operation --
   ----------------------------

   function Has_Position_Operation
     (Item : Slices_Client)
      return Boolean
   is (Rose.Capabilities."/="
     (Item.Position,
      Rose.Capabilities.Null_Capability));

   ------------------------------
   -- Has_Read_Count_Operation --
   ------------------------------

   function Has_Read_Count_Operation
     (Item : Slices_Client)
      return Boolean
   is (Rose.Capabilities."/="
     (Item.Read_Count,
      Rose.Capabilities.Null_Capability));

   ------------------------
   -- Has_Read_Operation --
   ------------------------

   function Has_Read_Operation
     (Item : Slices_Client)
      return Boolean
   is (Rose.Capabilities."/=" (Item.Read, Rose.Capabilities.Null_Capability));

   --------------------------------
   -- Has_Read_Storage_Operation --
   --------------------------------

   function Has_Read_Storage_Operation
     (Item : Slices_Client)
      return Boolean
   is (Rose.Capabilities."/="
     (Item.Read_Storage,
      Rose.Capabilities.Null_Capability));

   ----------
   -- Open --
   ----------

   procedure Open
     (Client        : out Slices_Client;
      Interface_Cap : Rose.Capabilities.Capability)
   is
      Params     : aliased Rose.Invocation.Invocation_Record;
      Caps       : Rose.Capabilities.Capability_Array
        (1 .. Subprogram_Count) :=
        (others => Rose.Capabilities.Null_Capability);
      Index      : Natural := 0;
      First      : Natural := Natural'Last;
      Bind_Ids   : constant Rose.System_Calls.Endpoint_Id_Array :=
        (Read_Endpoint,
         Read_Storage_Endpoint,
         Read_Count_Endpoint,
         Position_Endpoint);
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
      Client.Read := Caps (Read_Index + 1);
      Client.Read_Storage := Caps (Read_Storage_Index + 1);
      Client.Read_Count := Caps (Read_Count_Index + 1);
      Client.Position := Caps (Position_Index + 1);
      Client.Is_Open := Last_Error = Rose.Invocation.OK;
   end Open;

   ------------------
   -- Open_Cap_Set --
   ------------------

   procedure Open_Cap_Set
     (Client       : out Slices_Client;
      Read         : Rose.Capabilities.Capability;
      Read_Storage : Rose.Capabilities.Capability;
      Read_Count   : Rose.Capabilities.Capability;
      Position     : Rose.Capabilities.Capability)
   is
   begin
      Client.Interface_Cap := Rose.Capabilities.Null_Capability;
      Client.Read := Read;
      Client.Read_Storage := Read_Storage;
      Client.Read_Count := Read_Count;
      Client.Position := Position;
      Client.Is_Open := True;
   end Open_Cap_Set;

   --------------
   -- Position --
   --------------

   procedure Position
     (Item   : Slices_Client;
      Offset : out System.Storage_Elements.Storage_Offset)
   is
      Params : aliased Rose.Invocation.Invocation_Record;
      use type Rose.Capabilities.Capability;
   begin
      Rose.System_Calls.Initialize_Send (Params, Item.Position);
      Rose.System_Calls.Receive_Words (Params, 1);
      if Item.Position = Rose.Capabilities.Null_Capability then
         Params.Control.Flags (Rose.Invocation.Error) := True;
         Params.Control.Error := Rose.Invocation.Invalid_Operation;
      else
         Rose.System_Calls.Invoke_Capability (Params);
      end if;
      Last_Error := Rose.Invocation.OK;
      if Params.Control.Flags (Rose.Invocation.Error) then
         Last_Error := Params.Control.Error;
      end if;
      Offset :=
        System.Storage_Elements.Storage_Offset
          (Rose.System_Calls.Get_Word (Params, 0));
   end Position;

   ----------
   -- Read --
   ----------

   procedure Read
     (Item   : Slices_Client;
      Buffer : out System.Storage_Elements.Storage_Array;
      Last   : out System.Storage_Elements.Storage_Offset)
   is
      Params : aliased Rose.Invocation.Invocation_Record;
      use type Rose.Capabilities.Capability;
      use type System.Storage_Elements.Storage_Offset;
   begin
      Rose.System_Calls.Initialize_Send (Params, Item.Read);
      Rose.System_Calls.Receive_Buffer (Params, Buffer'Length);
      Rose.System_Calls.Receive_Words (Params, 1);
      if Item.Read = Rose.Capabilities.Null_Capability then
         Params.Control.Flags (Rose.Invocation.Error) := True;
         Params.Control.Error := Rose.Invocation.Invalid_Operation;
      else
         Rose.System_Calls.Invoke_Capability (Params);
      end if;
      Last_Error := Rose.Invocation.OK;
      if Params.Control.Flags (Rose.Invocation.Error) then
         Last_Error := Params.Control.Error;
      end if;
      Rose.System_Calls.Copy_Received_Buffer (Buffer'Length, Buffer'Address);
      Last :=
        Buffer'First - 1 + System.Storage_Elements.Storage_Offset
          (Rose.System_Calls.Get_Word (Params, 0));
   end Read;

   ----------------
   -- Read_Count --
   ----------------

   procedure Read_Count
     (Item   : Slices_Client;
      Buffer : out System.Storage_Elements.Storage_Array;
      Count  : out System.Storage_Elements.Storage_Count)
   is
      Params : aliased Rose.Invocation.Invocation_Record;
      use type Rose.Capabilities.Capability;
   begin
      Rose.System_Calls.Initialize_Send (Params, Item.Read_Count);
      Rose.System_Calls.Receive_Buffer (Params, Buffer'Length);
      Rose.System_Calls.Receive_Words (Params, 1);
      if Item.Read_Count = Rose.Capabilities.Null_Capability then
         Params.Control.Flags (Rose.Invocation.Error) := True;
         Params.Control.Error := Rose.Invocation.Invalid_Operation;
      else
         Rose.System_Calls.Invoke_Capability (Params);
      end if;
      Last_Error := Rose.Invocation.OK;
      if Params.Control.Flags (Rose.Invocation.Error) then
         Last_Error := Params.Control.Error;
      end if;
      Rose.System_Calls.Copy_Received_Buffer (Buffer'Length, Buffer'Address);
      Count :=
        System.Storage_Elements.Storage_Count
          (Rose.System_Calls.Get_Word (Params, 0));
   end Read_Count;

   ------------------
   -- Read_Storage --
   ------------------

   procedure Read_Storage
     (Item : Slices_Client;
      Data : out System.Storage_Elements.Storage_Array;
      Last : out System.Storage_Elements.Storage_Offset)
   is
      Params : aliased Rose.Invocation.Invocation_Record;
      use type Rose.Capabilities.Capability;
      use type System.Storage_Elements.Storage_Offset;
   begin
      Rose.System_Calls.Initialize_Send (Params, Item.Read_Storage);
      Rose.System_Calls.Receive_Buffer (Params, Data'Length);
      Rose.System_Calls.Receive_Words (Params, 1);
      if Item.Read_Storage = Rose.Capabilities.Null_Capability then
         Params.Control.Flags (Rose.Invocation.Error) := True;
         Params.Control.Error := Rose.Invocation.Invalid_Operation;
      else
         Rose.System_Calls.Invoke_Capability (Params);
      end if;
      Last_Error := Rose.Invocation.OK;
      if Params.Control.Flags (Rose.Invocation.Error) then
         Last_Error := Params.Control.Error;
      end if;
      Rose.System_Calls.Copy_Received_Buffer (Data'Length, Data'Address);
      Last :=
        Data'First - 1 + System.Storage_Elements.Storage_Offset
          (Rose.System_Calls.Get_Word (Params, 0));
   end Read_Storage;

end Rose.Interfaces.Slices.Client;
