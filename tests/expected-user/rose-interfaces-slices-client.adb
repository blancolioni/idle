with Rose.Interfaces.Objects;
with Rose.Invocation;
with Rose.System_Calls;
with Rose.System_Calls.Reasons;

package body Rose.Interfaces.Slices.Client is

   use type Rose.Invocation.Invocation_Error;

   procedure Load (Item : in out Slices_Client);

   -----------
   -- Close --
   -----------

   procedure Close (Client : in out Slices_Client) is
   begin
      if Client.Is_Open then
         Rose.System_Calls.Delete_Cap (Client.Read);
         Rose.System_Calls.Delete_Cap (Client.Read_Storage);
         Rose.System_Calls.Delete_Cap (Client.Read_Count);
         Rose.System_Calls.Delete_Cap (Client.Position);
      end if;
      Client.Is_Open := False;
      Rose.System_Calls.Delete_Cap (Client.Interface_Cap);
   end Close;

   --------------
   -- From_Cap --
   --------------

   function From_Cap
     (Cap : Rose.Capabilities.Capability)
      return Slices_Client
   is (Slices_Client'(Interface_Cap => Cap, others => <>));

   -----------------------
   -- Get_Interface_Cap --
   -----------------------

   function Get_Interface_Cap
     (Item : Slices_Client)
      return Rose.Capabilities.Capability
   is (Item.Interface_Cap);

   ----------------------
   -- Get_Position_Cap --
   ----------------------

   function Get_Position_Cap
     (Item : in out Slices_Client)
      return Rose.Capabilities.Capability
   is
   begin
      if not Item.Is_Open then
         Load (Item);
      end if;
      return Item.Position;
   end Get_Position_Cap;

   ------------------
   -- Get_Read_Cap --
   ------------------

   function Get_Read_Cap
     (Item : in out Slices_Client)
      return Rose.Capabilities.Capability
   is
   begin
      if not Item.Is_Open then
         Load (Item);
      end if;
      return Item.Read;
   end Get_Read_Cap;

   ------------------------
   -- Get_Read_Count_Cap --
   ------------------------

   function Get_Read_Count_Cap
     (Item : in out Slices_Client)
      return Rose.Capabilities.Capability
   is
   begin
      if not Item.Is_Open then
         Load (Item);
      end if;
      return Item.Read_Count;
   end Get_Read_Count_Cap;

   --------------------------
   -- Get_Read_Storage_Cap --
   --------------------------

   function Get_Read_Storage_Cap
     (Item : in out Slices_Client)
      return Rose.Capabilities.Capability
   is
   begin
      if not Item.Is_Open then
         Load (Item);
      end if;
      return Item.Read_Storage;
   end Get_Read_Storage_Cap;

   ----------------------------
   -- Has_Position_Operation --
   ----------------------------

   function Has_Position_Operation
     (Item : in out Slices_Client)
      return Boolean
   is
   begin
      if not Item.Is_Open then
         Load (Item);
      end if;
      return Rose.Capabilities."/="
        (Item.Position,
         Rose.Capabilities.Null_Capability);
   end Has_Position_Operation;

   ------------------------------
   -- Has_Read_Count_Operation --
   ------------------------------

   function Has_Read_Count_Operation
     (Item : in out Slices_Client)
      return Boolean
   is
   begin
      if not Item.Is_Open then
         Load (Item);
      end if;
      return Rose.Capabilities."/="
        (Item.Read_Count,
         Rose.Capabilities.Null_Capability);
   end Has_Read_Count_Operation;

   ------------------------
   -- Has_Read_Operation --
   ------------------------

   function Has_Read_Operation (Item : in out Slices_Client) return Boolean is
   begin
      if not Item.Is_Open then
         Load (Item);
      end if;
      return Rose.Capabilities."/="
        (Item.Read,
         Rose.Capabilities.Null_Capability);
   end Has_Read_Operation;

   --------------------------------
   -- Has_Read_Storage_Operation --
   --------------------------------

   function Has_Read_Storage_Operation
     (Item : in out Slices_Client)
      return Boolean
   is
   begin
      if not Item.Is_Open then
         Load (Item);
      end if;
      return Rose.Capabilities."/="
        (Item.Read_Storage,
         Rose.Capabilities.Null_Capability);
   end Has_Read_Storage_Operation;

   ----------
   -- Load --
   ----------

   procedure Load (Item : in out Slices_Client) is
      Params     : aliased Rose.Invocation.Invocation_Record;
      Caps       : Rose.Capabilities.Capability_Array (1 .. Subprogram_Count);
      Index      : Natural := 0;
      First      : Natural := Natural'Last;
      Bind_Ids   : constant Rose.System_Calls.Endpoint_Id_Array :=
        (Read_Endpoint,
         Read_Storage_Endpoint,
         Read_Count_Endpoint,
         Position_Endpoint);
      Bind_Error : Rose.Invocation.Invocation_Error;
   begin
      Rose.System_Calls.Bind
        (Item.Interface_Cap,
         Bind_Ids (1 .. 4),
         Caps (1 .. 4),
         Bind_Error);
      if Bind_Error /= Rose.Invocation.OK
        and then Bind_Error /= Rose.Invocation.Invalid_Operation
      then
         raise Rose.Interfaces.Objects.Invocation_Error with "Slices.Open";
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
                  raise Rose.Interfaces.Objects.Interrupted with "Slices.Open";
               end if;
               if Params.Control.Flags (Rose.Invocation.Error) then
                  raise Rose.Interfaces.Objects.Invocation_Error
                    with Rose.System_Calls.Reasons.Failure_Message
                      ("Slices.Open",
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
      Item.Read := Caps (Read_Index + 1);
      Item.Read_Storage := Caps (Read_Storage_Index + 1);
      Item.Read_Count := Caps (Read_Count_Index + 1);
      Item.Position := Caps (Position_Index + 1);
      Item.Is_Open := True;
   end Load;

   ----------
   -- Open --
   ----------

   procedure Open
     (Client        : out Slices_Client;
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

   overriding procedure Position
     (Item   : in out Slices_Client;
      Offset : out Ada.Streams.Stream_Element_Offset)
   is
      Params : aliased Rose.Invocation.Invocation_Record;
      use type Rose.Capabilities.Capability;
   begin
      if not Item.Is_Open then
         Load (Item);
      end if;
      Rose.System_Calls.Initialize_Send (Params, Item.Position);
      Rose.System_Calls.Receive_Words (Params, 1);
      if Item.Position = Rose.Capabilities.Null_Capability then
         Params.Control.Flags (Rose.Invocation.Error) := True;
         Params.Control.Error := Rose.Invocation.Invalid_Operation;
      else
         Rose.System_Calls.Invoke_Capability (Params);
      end if;
      if Params.Control.Flags (Rose.Invocation.Error)
        and then Params.Control.Error = Rose.Invocation.Interrupted
      then
         raise Rose.Interfaces.Objects.Interrupted with "Slices.Position";
      end if;
      if Params.Control.Flags (Rose.Invocation.Error) then
         raise Rose.Interfaces.Objects.Invocation_Error
           with Rose.System_Calls.Reasons.Failure_Message
             ("Slices.Position",
              Params);
      end if;
      Offset :=
        Ada.Streams.Stream_Element_Offset
          (Rose.System_Calls.Get_Word (Params, 0));
   end Position;

   ----------
   -- Read --
   ----------

   overriding procedure Read
     (Item   : in out Slices_Client;
      Buffer : out Ada.Streams.Stream_Element_Array;
      Last   : out Ada.Streams.Stream_Element_Offset)
   is
      Params : aliased Rose.Invocation.Invocation_Record;
      use type Rose.Capabilities.Capability;
      use type Ada.Streams.Stream_Element_Offset;
   begin
      if not Item.Is_Open then
         Load (Item);
      end if;
      Rose.System_Calls.Initialize_Send (Params, Item.Read);
      Rose.System_Calls.Receive_Buffer (Params, Buffer'Length);
      Rose.System_Calls.Receive_Words (Params, 1);
      if Item.Read = Rose.Capabilities.Null_Capability then
         Params.Control.Flags (Rose.Invocation.Error) := True;
         Params.Control.Error := Rose.Invocation.Invalid_Operation;
      else
         Rose.System_Calls.Invoke_Capability (Params);
      end if;
      if Params.Control.Flags (Rose.Invocation.Error)
        and then Params.Control.Error = Rose.Invocation.Interrupted
      then
         raise Rose.Interfaces.Objects.Interrupted with "Slices.Read";
      end if;
      if Params.Control.Flags (Rose.Invocation.Error) then
         raise Rose.Interfaces.Objects.Invocation_Error
           with Rose.System_Calls.Reasons.Failure_Message
             ("Slices.Read",
              Params);
      end if;
      Rose.System_Calls.Copy_Received_Buffer (Buffer'Length, Buffer'Address);
      Last :=
        Buffer'First - 1 + Ada.Streams.Stream_Element_Offset
          (Rose.System_Calls.Get_Word (Params, 0));
   end Read;

   ----------------
   -- Read_Count --
   ----------------

   overriding procedure Read_Count
     (Item   : in out Slices_Client;
      Buffer : out Ada.Streams.Stream_Element_Array;
      Count  : out Ada.Streams.Stream_Element_Count)
   is
      Params : aliased Rose.Invocation.Invocation_Record;
      use type Rose.Capabilities.Capability;
   begin
      if not Item.Is_Open then
         Load (Item);
      end if;
      Rose.System_Calls.Initialize_Send (Params, Item.Read_Count);
      Rose.System_Calls.Receive_Buffer (Params, Buffer'Length);
      Rose.System_Calls.Receive_Words (Params, 1);
      if Item.Read_Count = Rose.Capabilities.Null_Capability then
         Params.Control.Flags (Rose.Invocation.Error) := True;
         Params.Control.Error := Rose.Invocation.Invalid_Operation;
      else
         Rose.System_Calls.Invoke_Capability (Params);
      end if;
      if Params.Control.Flags (Rose.Invocation.Error)
        and then Params.Control.Error = Rose.Invocation.Interrupted
      then
         raise Rose.Interfaces.Objects.Interrupted with "Slices.Read_Count";
      end if;
      if Params.Control.Flags (Rose.Invocation.Error) then
         raise Rose.Interfaces.Objects.Invocation_Error
           with Rose.System_Calls.Reasons.Failure_Message
             ("Slices.Read_Count",
              Params);
      end if;
      Rose.System_Calls.Copy_Received_Buffer (Buffer'Length, Buffer'Address);
      Count :=
        Ada.Streams.Stream_Element_Count
          (Rose.System_Calls.Get_Word (Params, 0));
   end Read_Count;

   ------------------
   -- Read_Storage --
   ------------------

   overriding procedure Read_Storage
     (Item : in out Slices_Client;
      Data : out System.Storage_Elements.Storage_Array;
      Last : out System.Storage_Elements.Storage_Offset)
   is
      Params : aliased Rose.Invocation.Invocation_Record;
      use type Rose.Capabilities.Capability;
      use type System.Storage_Elements.Storage_Offset;
   begin
      if not Item.Is_Open then
         Load (Item);
      end if;
      Rose.System_Calls.Initialize_Send (Params, Item.Read_Storage);
      Rose.System_Calls.Receive_Buffer (Params, Data'Length);
      Rose.System_Calls.Receive_Words (Params, 1);
      if Item.Read_Storage = Rose.Capabilities.Null_Capability then
         Params.Control.Flags (Rose.Invocation.Error) := True;
         Params.Control.Error := Rose.Invocation.Invalid_Operation;
      else
         Rose.System_Calls.Invoke_Capability (Params);
      end if;
      if Params.Control.Flags (Rose.Invocation.Error)
        and then Params.Control.Error = Rose.Invocation.Interrupted
      then
         raise Rose.Interfaces.Objects.Interrupted with "Slices.Read_Storage";
      end if;
      if Params.Control.Flags (Rose.Invocation.Error) then
         raise Rose.Interfaces.Objects.Invocation_Error
           with Rose.System_Calls.Reasons.Failure_Message
             ("Slices.Read_Storage",
              Params);
      end if;
      Rose.System_Calls.Copy_Received_Buffer (Data'Length, Data'Address);
      Last :=
        Data'First - 1 + System.Storage_Elements.Storage_Offset
          (Rose.System_Calls.Get_Word (Params, 0));
   end Read_Storage;

   ----------------
   -- Slices_Cap --
   ----------------

   overriding function Slices_Cap
     (Item : in out Slices_Client)
      return Rose.Capabilities.Capability
   is (Item.Interface_Cap);

end Rose.Interfaces.Slices.Client;
