with Rose.Interfaces.Objects;
with Rose.Invocation;
with Rose.System_Calls;
with Rose.System_Calls.Reasons;

package body Rose.Interfaces.Seekable_File_Reader.Client is

   use type Rose.Invocation.Invocation_Error;

   procedure Load (Item : in out Seekable_File_Reader_Client);

   -----------
   -- Close --
   -----------

   procedure Close (Client : in out Seekable_File_Reader_Client) is
      use type Rose.Capabilities.Capability;
   begin
      if Client.Is_Open
        or else Client.Interface_Cap /= Rose.Capabilities.Null_Capability
      then
         begin
            Release (Client);
         exception
            when Rose.Interfaces.Objects.Invocation_Error =>
               null;
         end;
      end if;
      if Client.Is_Open then
         Rose.System_Calls.Delete_Cap (Client.Read);
         Rose.System_Calls.Delete_Cap (Client.Release);
         Rose.System_Calls.Delete_Cap (Client.Seek);
      end if;
      Client.Is_Open := False;
      if Client.Stream_Reader_Interface_Cap /= Rose.Capabilities
        .Null_Capability
      then
         Rose.System_Calls.Delete_Cap (Client.Stream_Reader_Interface_Cap);
         Client.Stream_Reader_Interface_Cap :=
           Rose.Capabilities.Null_Capability;
      end if;
      if Client.Resource_Interface_Cap /= Rose.Capabilities.Null_Capability
      then
         Rose.System_Calls.Delete_Cap (Client.Resource_Interface_Cap);
         Client.Resource_Interface_Cap := Rose.Capabilities.Null_Capability;
      end if;
      if Client.File_Reader_Interface_Cap /= Rose.Capabilities.Null_Capability
      then
         Rose.System_Calls.Delete_Cap (Client.File_Reader_Interface_Cap);
         Client.File_Reader_Interface_Cap := Rose.Capabilities.Null_Capability;
      end if;
      if Client.Seekable_Interface_Cap /= Rose.Capabilities.Null_Capability
      then
         Rose.System_Calls.Delete_Cap (Client.Seekable_Interface_Cap);
         Client.Seekable_Interface_Cap := Rose.Capabilities.Null_Capability;
      end if;
      Rose.System_Calls.Delete_Cap (Client.Interface_Cap);
   end Close;

   ---------------------
   -- File_Reader_Cap --
   ---------------------

   overriding function File_Reader_Cap
     (Item : in out Seekable_File_Reader_Client)
      return Rose.Capabilities.Capability
   is
      use type Rose.Capabilities.Capability;
      Params : aliased Rose.Invocation.Invocation_Record;
   begin
      if Item.File_Reader_Interface_Cap = Rose.Capabilities.Null_Capability
        and then Item.Interface_Cap /= Rose.Capabilities.Null_Capability
      then
         Rose.System_Calls.Initialize_Send (Params, Item.Interface_Cap);
         Rose.System_Calls.Send_Word (Params, Natural (3));
         Rose.System_Calls.Receive_Caps (Params, 1);
         Rose.System_Calls.Invoke_Capability (Params);
         if Params.Control.Flags (Rose.Invocation.Error)
           and then Params.Control.Error = Rose.Invocation.Interrupted
         then
            raise Rose.Interfaces.Objects.Interrupted
              with "Seekable_File_Reader.File_Reader_Cap";
         end if;
         if Params.Control.Flags (Rose.Invocation.Error) then
            raise Rose.Interfaces.Objects.Invocation_Error
              with Rose.System_Calls.Reasons.Failure_Message
                ("Seekable_File_Reader.File_Reader_Cap",
                 Params);
         end if;
         Item.File_Reader_Interface_Cap :=
           Rose.Invocation.Sent_Cap (Params, 0);
      end if;
      return Item.File_Reader_Interface_Cap;
   end File_Reader_Cap;

   ------------
   -- Forget --
   ------------

   procedure Forget (Client : in out Seekable_File_Reader_Client) is
      use type Rose.Capabilities.Capability;
   begin
      if Client.Is_Open then
         Rose.System_Calls.Delete_Cap (Client.Read);
         Rose.System_Calls.Delete_Cap (Client.Release);
         Rose.System_Calls.Delete_Cap (Client.Seek);
      end if;
      Client.Is_Open := False;
      if Client.Stream_Reader_Interface_Cap /= Rose.Capabilities
        .Null_Capability
      then
         Rose.System_Calls.Delete_Cap (Client.Stream_Reader_Interface_Cap);
         Client.Stream_Reader_Interface_Cap :=
           Rose.Capabilities.Null_Capability;
      end if;
      if Client.Resource_Interface_Cap /= Rose.Capabilities.Null_Capability
      then
         Rose.System_Calls.Delete_Cap (Client.Resource_Interface_Cap);
         Client.Resource_Interface_Cap := Rose.Capabilities.Null_Capability;
      end if;
      if Client.File_Reader_Interface_Cap /= Rose.Capabilities.Null_Capability
      then
         Rose.System_Calls.Delete_Cap (Client.File_Reader_Interface_Cap);
         Client.File_Reader_Interface_Cap := Rose.Capabilities.Null_Capability;
      end if;
      if Client.Seekable_Interface_Cap /= Rose.Capabilities.Null_Capability
      then
         Rose.System_Calls.Delete_Cap (Client.Seekable_Interface_Cap);
         Client.Seekable_Interface_Cap := Rose.Capabilities.Null_Capability;
      end if;
      Rose.System_Calls.Delete_Cap (Client.Interface_Cap);
   end Forget;

   --------------
   -- From_Cap --
   --------------

   function From_Cap
     (Cap : Rose.Capabilities.Capability)
      return Seekable_File_Reader_Client
   is (Seekable_File_Reader_Client'(Interface_Cap => Cap, others => <>));

   -----------------------
   -- Get_Interface_Cap --
   -----------------------

   function Get_Interface_Cap
     (Item : Seekable_File_Reader_Client)
      return Rose.Capabilities.Capability
   is (Item.Interface_Cap);

   ------------------
   -- Get_Read_Cap --
   ------------------

   function Get_Read_Cap
     (Item : in out Seekable_File_Reader_Client)
      return Rose.Capabilities.Capability
   is
   begin
      if not Item.Is_Open then
         Load (Item);
      end if;
      return Item.Read;
   end Get_Read_Cap;

   ---------------------
   -- Get_Release_Cap --
   ---------------------

   function Get_Release_Cap
     (Item : in out Seekable_File_Reader_Client)
      return Rose.Capabilities.Capability
   is
   begin
      if not Item.Is_Open then
         Load (Item);
      end if;
      return Item.Release;
   end Get_Release_Cap;

   ------------------
   -- Get_Seek_Cap --
   ------------------

   function Get_Seek_Cap
     (Item : in out Seekable_File_Reader_Client)
      return Rose.Capabilities.Capability
   is
   begin
      if not Item.Is_Open then
         Load (Item);
      end if;
      return Item.Seek;
   end Get_Seek_Cap;

   ------------------------
   -- Has_Read_Operation --
   ------------------------

   function Has_Read_Operation
     (Item : in out Seekable_File_Reader_Client)
      return Boolean
   is
   begin
      if not Item.Is_Open then
         Load (Item);
      end if;
      return Rose.Capabilities."/="
        (Item.Read,
         Rose.Capabilities.Null_Capability);
   end Has_Read_Operation;

   ---------------------------
   -- Has_Release_Operation --
   ---------------------------

   function Has_Release_Operation
     (Item : in out Seekable_File_Reader_Client)
      return Boolean
   is
   begin
      if not Item.Is_Open then
         Load (Item);
      end if;
      return Rose.Capabilities."/="
        (Item.Release,
         Rose.Capabilities.Null_Capability);
   end Has_Release_Operation;

   ------------------------
   -- Has_Seek_Operation --
   ------------------------

   function Has_Seek_Operation
     (Item : in out Seekable_File_Reader_Client)
      return Boolean
   is
   begin
      if not Item.Is_Open then
         Load (Item);
      end if;
      return Rose.Capabilities."/="
        (Item.Seek,
         Rose.Capabilities.Null_Capability);
   end Has_Seek_Operation;

   ----------
   -- Load --
   ----------

   procedure Load (Item : in out Seekable_File_Reader_Client) is
      Params     : aliased Rose.Invocation.Invocation_Record;
      Caps       : Rose.Capabilities.Capability_Array (1 .. Subprogram_Count);
      Index      : Natural := 0;
      First      : Natural := Natural'Last;
      Bind_Ids   : constant Rose.System_Calls.Endpoint_Id_Array :=
        (Read_Endpoint,
         Release_Endpoint,
         Seek_Endpoint);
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
           with "Seekable_File_Reader.Open";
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
                    with "Seekable_File_Reader.Open";
               end if;
               if Params.Control.Flags (Rose.Invocation.Error) then
                  raise Rose.Interfaces.Objects.Invocation_Error
                    with Rose.System_Calls.Reasons.Failure_Message
                      ("Seekable_File_Reader.Open",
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
      Item.Release := Caps (Release_Index + 1);
      Item.Seek := Caps (Seek_Index + 1);
      Item.Is_Open := True;
   end Load;

   ----------
   -- Open --
   ----------

   procedure Open
     (Client        : out Seekable_File_Reader_Client;
      Interface_Cap : Rose.Capabilities.Capability)
   is
   begin
      Client.Is_Open := False;
      Client.Interface_Cap := Interface_Cap;
      Client.Stream_Reader_Interface_Cap := Rose.Capabilities.Null_Capability;
      Client.Resource_Interface_Cap := Rose.Capabilities.Null_Capability;
      Client.File_Reader_Interface_Cap := Rose.Capabilities.Null_Capability;
      Client.Seekable_Interface_Cap := Rose.Capabilities.Null_Capability;
   end Open;

   ------------------
   -- Open_Cap_Set --
   ------------------

   procedure Open_Cap_Set
     (Client  : out Seekable_File_Reader_Client;
      Read    : Rose.Capabilities.Capability;
      Release : Rose.Capabilities.Capability;
      Seek    : Rose.Capabilities.Capability)
   is
   begin
      Client.Interface_Cap := Rose.Capabilities.Null_Capability;
      Client.Read := Read;
      Client.Release := Release;
      Client.Seek := Seek;
      Client.Is_Open := True;
   end Open_Cap_Set;

   ----------
   -- Read --
   ----------

   overriding procedure Read
     (Item   : in out Seekable_File_Reader_Client;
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
         raise Rose.Interfaces.Objects.Interrupted
           with "Seekable_File_Reader.Read";
      end if;
      if Params.Control.Flags (Rose.Invocation.Error) then
         raise Rose.Interfaces.Objects.Invocation_Error
           with Rose.System_Calls.Reasons.Failure_Message
             ("Seekable_File_Reader.Read",
              Params);
      end if;
      Rose.System_Calls.Copy_Received_Buffer (Buffer'Length, Buffer'Address);
      Last :=
        System.Storage_Elements.Storage_Count
          (Rose.System_Calls.Get_Word (Params, 0));
   end Read;

   -------------
   -- Release --
   -------------

   overriding procedure Release (Item : in out Seekable_File_Reader_Client) is
      Params : aliased Rose.Invocation.Invocation_Record;
      use type Rose.Capabilities.Capability;
   begin
      if not Item.Is_Open then
         Load (Item);
      end if;
      Rose.System_Calls.Initialize_Send (Params, Item.Release);
      if Item.Release = Rose.Capabilities.Null_Capability then
         Params.Control.Flags (Rose.Invocation.Error) := True;
         Params.Control.Error := Rose.Invocation.Invalid_Operation;
      else
         Rose.System_Calls.Invoke_Capability (Params);
      end if;
      if Params.Control.Flags (Rose.Invocation.Error)
        and then Params.Control.Error = Rose.Invocation.Interrupted
      then
         raise Rose.Interfaces.Objects.Interrupted
           with "Seekable_File_Reader.Release";
      end if;
      if Params.Control.Flags (Rose.Invocation.Error) then
         raise Rose.Interfaces.Objects.Invocation_Error
           with Rose.System_Calls.Reasons.Failure_Message
             ("Seekable_File_Reader.Release",
              Params);
      end if;
   end Release;

   ------------------
   -- Resource_Cap --
   ------------------

   overriding function Resource_Cap
     (Item : in out Seekable_File_Reader_Client)
      return Rose.Capabilities.Capability
   is
      use type Rose.Capabilities.Capability;
      Params : aliased Rose.Invocation.Invocation_Record;
   begin
      if Item.Resource_Interface_Cap = Rose.Capabilities.Null_Capability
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
              with "Seekable_File_Reader.Resource_Cap";
         end if;
         if Params.Control.Flags (Rose.Invocation.Error) then
            raise Rose.Interfaces.Objects.Invocation_Error
              with Rose.System_Calls.Reasons.Failure_Message
                ("Seekable_File_Reader.Resource_Cap",
                 Params);
         end if;
         Item.Resource_Interface_Cap := Rose.Invocation.Sent_Cap (Params, 0);
      end if;
      return Item.Resource_Interface_Cap;
   end Resource_Cap;

   ----------
   -- Seek --
   ----------

   overriding procedure Seek
     (Item              : in out Seekable_File_Reader_Client;
      Offset_From_Start : Rose.Words.Word_64)
   is
      Params : aliased Rose.Invocation.Invocation_Record;
      use type Rose.Capabilities.Capability;
   begin
      if not Item.Is_Open then
         Load (Item);
      end if;
      Rose.System_Calls.Initialize_Send (Params, Item.Seek);
      Rose.System_Calls.Send_Word (Params, Offset_From_Start);
      if Item.Seek = Rose.Capabilities.Null_Capability then
         Params.Control.Flags (Rose.Invocation.Error) := True;
         Params.Control.Error := Rose.Invocation.Invalid_Operation;
      else
         Rose.System_Calls.Invoke_Capability (Params);
      end if;
      if Params.Control.Flags (Rose.Invocation.Error)
        and then Params.Control.Error = Rose.Invocation.Interrupted
      then
         raise Rose.Interfaces.Objects.Interrupted
           with "Seekable_File_Reader.Seek";
      end if;
      if Params.Control.Flags (Rose.Invocation.Error) then
         raise Rose.Interfaces.Objects.Invocation_Error
           with Rose.System_Calls.Reasons.Failure_Message
             ("Seekable_File_Reader.Seek",
              Params);
      end if;
   end Seek;

   ------------------
   -- Seekable_Cap --
   ------------------

   overriding function Seekable_Cap
     (Item : in out Seekable_File_Reader_Client)
      return Rose.Capabilities.Capability
   is
      use type Rose.Capabilities.Capability;
      Params : aliased Rose.Invocation.Invocation_Record;
   begin
      if Item.Seekable_Interface_Cap = Rose.Capabilities.Null_Capability
        and then Item.Interface_Cap /= Rose.Capabilities.Null_Capability
      then
         Rose.System_Calls.Initialize_Send (Params, Item.Interface_Cap);
         Rose.System_Calls.Send_Word (Params, Natural (4));
         Rose.System_Calls.Receive_Caps (Params, 1);
         Rose.System_Calls.Invoke_Capability (Params);
         if Params.Control.Flags (Rose.Invocation.Error)
           and then Params.Control.Error = Rose.Invocation.Interrupted
         then
            raise Rose.Interfaces.Objects.Interrupted
              with "Seekable_File_Reader.Seekable_Cap";
         end if;
         if Params.Control.Flags (Rose.Invocation.Error) then
            raise Rose.Interfaces.Objects.Invocation_Error
              with Rose.System_Calls.Reasons.Failure_Message
                ("Seekable_File_Reader.Seekable_Cap",
                 Params);
         end if;
         Item.Seekable_Interface_Cap := Rose.Invocation.Sent_Cap (Params, 0);
      end if;
      return Item.Seekable_Interface_Cap;
   end Seekable_Cap;

   ------------------------------
   -- Seekable_File_Reader_Cap --
   ------------------------------

   overriding function Seekable_File_Reader_Cap
     (Item : in out Seekable_File_Reader_Client)
      return Rose.Capabilities.Capability
   is (Item.Interface_Cap);

   -----------------------
   -- Stream_Reader_Cap --
   -----------------------

   overriding function Stream_Reader_Cap
     (Item : in out Seekable_File_Reader_Client)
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
              with "Seekable_File_Reader.Stream_Reader_Cap";
         end if;
         if Params.Control.Flags (Rose.Invocation.Error) then
            raise Rose.Interfaces.Objects.Invocation_Error
              with Rose.System_Calls.Reasons.Failure_Message
                ("Seekable_File_Reader.Stream_Reader_Cap",
                 Params);
         end if;
         Item.Stream_Reader_Interface_Cap :=
           Rose.Invocation.Sent_Cap (Params, 0);
      end if;
      return Item.Stream_Reader_Interface_Cap;
   end Stream_Reader_Cap;

end Rose.Interfaces.Seekable_File_Reader.Client;
