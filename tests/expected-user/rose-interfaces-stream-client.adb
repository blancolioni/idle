with Rose.Interfaces.Objects;
with Rose.Invocation;
with Rose.System_Calls;
with Rose.System_Calls.Reasons;

package body Rose.Interfaces.Stream.Client is

   use type Rose.Invocation.Invocation_Error;

   procedure Load (Item : in out Stream_Client);

   -----------
   -- Close --
   -----------

   procedure Close (Client : in out Stream_Client) is
      use type Rose.Capabilities.Capability;
   begin
      if Client.Is_Open then
         Rose.System_Calls.Delete_Cap (Client.Read);
         Rose.System_Calls.Delete_Cap (Client.Write);
      end if;
      Client.Is_Open := False;
      if Client.Stream_Reader_Interface_Cap /= Rose.Capabilities
        .Null_Capability
      then
         Rose.System_Calls.Delete_Cap (Client.Stream_Reader_Interface_Cap);
         Client.Stream_Reader_Interface_Cap :=
           Rose.Capabilities.Null_Capability;
      end if;
      if Client.Stream_Writer_Interface_Cap /= Rose.Capabilities
        .Null_Capability
      then
         Rose.System_Calls.Delete_Cap (Client.Stream_Writer_Interface_Cap);
         Client.Stream_Writer_Interface_Cap :=
           Rose.Capabilities.Null_Capability;
      end if;
      Rose.System_Calls.Delete_Cap (Client.Interface_Cap);
   end Close;

   --------------
   -- From_Cap --
   --------------

   function From_Cap
     (Cap : Rose.Capabilities.Capability)
      return Stream_Client
   is (Stream_Client'(Interface_Cap => Cap, others => <>));

   -----------------------
   -- Get_Interface_Cap --
   -----------------------

   function Get_Interface_Cap
     (Item : Stream_Client)
      return Rose.Capabilities.Capability
   is (Item.Interface_Cap);

   ------------------
   -- Get_Read_Cap --
   ------------------

   function Get_Read_Cap
     (Item : in out Stream_Client)
      return Rose.Capabilities.Capability
   is
   begin
      if not Item.Is_Open then
         Load (Item);
      end if;
      return Item.Read;
   end Get_Read_Cap;

   -------------------
   -- Get_Write_Cap --
   -------------------

   function Get_Write_Cap
     (Item : in out Stream_Client)
      return Rose.Capabilities.Capability
   is
   begin
      if not Item.Is_Open then
         Load (Item);
      end if;
      return Item.Write;
   end Get_Write_Cap;

   ------------------------
   -- Has_Read_Operation --
   ------------------------

   function Has_Read_Operation (Item : in out Stream_Client) return Boolean is
   begin
      if not Item.Is_Open then
         Load (Item);
      end if;
      return Rose.Capabilities."/="
        (Item.Read,
         Rose.Capabilities.Null_Capability);
   end Has_Read_Operation;

   -------------------------
   -- Has_Write_Operation --
   -------------------------

   function Has_Write_Operation (Item : in out Stream_Client) return Boolean is
   begin
      if not Item.Is_Open then
         Load (Item);
      end if;
      return Rose.Capabilities."/="
        (Item.Write,
         Rose.Capabilities.Null_Capability);
   end Has_Write_Operation;

   ----------
   -- Load --
   ----------

   procedure Load (Item : in out Stream_Client) is
      Params     : aliased Rose.Invocation.Invocation_Record;
      Caps       : Rose.Capabilities.Capability_Array (1 .. Subprogram_Count);
      Index      : Natural := 0;
      First      : Natural := Natural'Last;
      Bind_Ids   : constant Rose.System_Calls.Endpoint_Id_Array :=
        (Read_Endpoint,
         Write_Endpoint);
      Bind_Error : Rose.Invocation.Invocation_Error;
   begin
      Rose.System_Calls.Bind
        (Item.Interface_Cap,
         Bind_Ids (1 .. 2),
         Caps (1 .. 2),
         Bind_Error);
      if Bind_Error /= Rose.Invocation.OK
        and then Bind_Error /= Rose.Invocation.Invalid_Operation
      then
         raise Rose.Interfaces.Objects.Invocation_Error with "Stream.Open";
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
                  raise Rose.Interfaces.Objects.Interrupted with "Stream.Open";
               end if;
               if Params.Control.Flags (Rose.Invocation.Error) then
                  raise Rose.Interfaces.Objects.Invocation_Error
                    with Rose.System_Calls.Reasons.Failure_Message
                      ("Stream.Open",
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
      Item.Write := Caps (Write_Index + 1);
      Item.Is_Open := True;
   end Load;

   ----------
   -- Open --
   ----------

   procedure Open
     (Client        : out Stream_Client;
      Interface_Cap : Rose.Capabilities.Capability)
   is
   begin
      Client.Is_Open := False;
      Client.Interface_Cap := Interface_Cap;
      Client.Stream_Reader_Interface_Cap := Rose.Capabilities.Null_Capability;
      Client.Stream_Writer_Interface_Cap := Rose.Capabilities.Null_Capability;
   end Open;

   ------------------
   -- Open_Cap_Set --
   ------------------

   procedure Open_Cap_Set
     (Client : out Stream_Client;
      Read   : Rose.Capabilities.Capability;
      Write  : Rose.Capabilities.Capability)
   is
   begin
      Client.Interface_Cap := Rose.Capabilities.Null_Capability;
      Client.Read := Read;
      Client.Write := Write;
      Client.Is_Open := True;
   end Open_Cap_Set;

   ----------
   -- Read --
   ----------

   overriding procedure Read
     (Item   : in out Stream_Client;
      Buffer : out System.Storage_Elements.Storage_Array;
      Last   : out System.Storage_Elements.Storage_Count)
   is
      Params : aliased Rose.Invocation.Invocation_Record;
      use type Rose.Capabilities.Capability;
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
         raise Rose.Interfaces.Objects.Interrupted with "Stream.Read";
      end if;
      if Params.Control.Flags (Rose.Invocation.Error) then
         raise Rose.Interfaces.Objects.Invocation_Error
           with Rose.System_Calls.Reasons.Failure_Message
             ("Stream.Read",
              Params);
      end if;
      Rose.System_Calls.Copy_Received_Buffer (Buffer'Length, Buffer'Address);
      Last :=
        System.Storage_Elements.Storage_Count
          (Rose.System_Calls.Get_Word (Params, 0));
   end Read;

   ----------------
   -- Stream_Cap --
   ----------------

   overriding function Stream_Cap
     (Item : in out Stream_Client)
      return Rose.Capabilities.Capability
   is (Item.Interface_Cap);

   -----------------------
   -- Stream_Reader_Cap --
   -----------------------

   overriding function Stream_Reader_Cap
     (Item : in out Stream_Client)
      return Rose.Capabilities.Capability
   is
      use type Rose.Capabilities.Capability;
      Params : aliased Rose.Invocation.Invocation_Record;
   begin
      if Item.Stream_Reader_Interface_Cap = Rose.Capabilities.Null_Capability
        and then Item.Interface_Cap /= Rose.Capabilities.Null_Capability
      then
         Rose.System_Calls.Initialize_Send (Params, Item.Interface_Cap);
         Rose.System_Calls.Send_Word (Params, Natural (1));
         Rose.System_Calls.Receive_Caps (Params, 1);
         Rose.System_Calls.Invoke_Capability (Params);
         if Params.Control.Flags (Rose.Invocation.Error)
           and then Params.Control.Error = Rose.Invocation.Interrupted
         then
            raise Rose.Interfaces.Objects.Interrupted
              with "Stream.Stream_Reader_Cap";
         end if;
         if Params.Control.Flags (Rose.Invocation.Error) then
            raise Rose.Interfaces.Objects.Invocation_Error
              with Rose.System_Calls.Reasons.Failure_Message
                ("Stream.Stream_Reader_Cap",
                 Params);
         end if;
         Item.Stream_Reader_Interface_Cap :=
           Rose.Invocation.Sent_Cap (Params, 0);
      end if;
      return Item.Stream_Reader_Interface_Cap;
   end Stream_Reader_Cap;

   -----------------------
   -- Stream_Writer_Cap --
   -----------------------

   overriding function Stream_Writer_Cap
     (Item : in out Stream_Client)
      return Rose.Capabilities.Capability
   is
      use type Rose.Capabilities.Capability;
      Params : aliased Rose.Invocation.Invocation_Record;
   begin
      if Item.Stream_Writer_Interface_Cap = Rose.Capabilities.Null_Capability
        and then Item.Interface_Cap /= Rose.Capabilities.Null_Capability
      then
         Rose.System_Calls.Initialize_Send (Params, Item.Interface_Cap);
         Rose.System_Calls.Send_Word (Params, Natural (2));
         Rose.System_Calls.Receive_Caps (Params, 1);
         Rose.System_Calls.Invoke_Capability (Params);
         if Params.Control.Flags (Rose.Invocation.Error)
           and then Params.Control.Error = Rose.Invocation.Interrupted
         then
            raise Rose.Interfaces.Objects.Interrupted
              with "Stream.Stream_Writer_Cap";
         end if;
         if Params.Control.Flags (Rose.Invocation.Error) then
            raise Rose.Interfaces.Objects.Invocation_Error
              with Rose.System_Calls.Reasons.Failure_Message
                ("Stream.Stream_Writer_Cap",
                 Params);
         end if;
         Item.Stream_Writer_Interface_Cap :=
           Rose.Invocation.Sent_Cap (Params, 0);
      end if;
      return Item.Stream_Writer_Interface_Cap;
   end Stream_Writer_Cap;

   -----------
   -- Write --
   -----------

   overriding procedure Write
     (Item   : in out Stream_Client;
      Buffer : Ada.Streams.Stream_Element_Array)
   is
      Params         : aliased Rose.Invocation.Invocation_Record;
      Buffer_Storage : System.Storage_Elements.Storage_Array
        (1 .. Buffer'Length)
        with Import, Address => Buffer'Address;
      use type Rose.Capabilities.Capability;
   begin
      if not Item.Is_Open then
         Load (Item);
      end if;
      Rose.System_Calls.Initialize_Send (Params, Item.Write);
      Rose.System_Calls.Send_Storage_Array (Params, Buffer_Storage, False);
      if Item.Write = Rose.Capabilities.Null_Capability then
         Params.Control.Flags (Rose.Invocation.Error) := True;
         Params.Control.Error := Rose.Invocation.Invalid_Operation;
      else
         Rose.System_Calls.Invoke_Capability (Params);
      end if;
      if Params.Control.Flags (Rose.Invocation.Error)
        and then Params.Control.Error = Rose.Invocation.Interrupted
      then
         raise Rose.Interfaces.Objects.Interrupted with "Stream.Write";
      end if;
      if Params.Control.Flags (Rose.Invocation.Error) then
         raise Rose.Interfaces.Objects.Invocation_Error
           with Rose.System_Calls.Reasons.Failure_Message
             ("Stream.Write",
              Params);
      end if;
   end Write;

end Rose.Interfaces.Stream.Client;
