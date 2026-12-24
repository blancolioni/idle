with Rose.System_Calls;

package body Rose.Interfaces.Transactional_Writable_File.Client is

   use type Rose.Invocation.Invocation_Error;

   Last_Error : Rose.Invocation.Invocation_Error := Rose.Invocation.OK;

   -----------
   -- Close --
   -----------

   procedure Close (Client : in out Transactional_Writable_File_Client) is
   begin
      if Client.Is_Open then
         Release (Client);
      end if;
      Client.Is_Open := False;
      Rose.System_Calls.Delete_Cap (Client.Size);
      Rose.System_Calls.Delete_Cap (Client.Open_Reader);
      Rose.System_Calls.Delete_Cap (Client.Open_Seekable_Reader);
      Rose.System_Calls.Delete_Cap (Client.Write);
      Rose.System_Calls.Delete_Cap (Client.Truncate);
      Rose.System_Calls.Delete_Cap (Client.New_Version);
      Rose.System_Calls.Delete_Cap (Client.Commit);
      Rose.System_Calls.Delete_Cap (Client.Rollback);
      Rose.System_Calls.Delete_Cap (Client.Release);
      Rose.System_Calls.Delete_Cap (Client.Interface_Cap);
   end Close;

   ------------
   -- Commit --
   ------------

   procedure Commit (Item : Transactional_Writable_File_Client) is
      Params : aliased Rose.Invocation.Invocation_Record;
      use type Rose.Capabilities.Capability;
   begin
      Rose.System_Calls.Initialize_Send (Params, Item.Commit);
      if Item.Commit = Rose.Capabilities.Null_Capability then
         Params.Control.Flags (Rose.Invocation.Error) := True;
         Params.Control.Error := Rose.Invocation.Invalid_Operation;
      else
         Rose.System_Calls.Invoke_Capability (Params);
      end if;
      Last_Error := Rose.Invocation.OK;
      if Params.Control.Flags (Rose.Invocation.Error) then
         Last_Error := Params.Control.Error;
      end if;
   end Commit;

   ------------
   -- Forget --
   ------------

   procedure Forget (Client : in out Transactional_Writable_File_Client) is
   begin
      Client.Is_Open := False;
      Rose.System_Calls.Delete_Cap (Client.Size);
      Rose.System_Calls.Delete_Cap (Client.Open_Reader);
      Rose.System_Calls.Delete_Cap (Client.Open_Seekable_Reader);
      Rose.System_Calls.Delete_Cap (Client.Write);
      Rose.System_Calls.Delete_Cap (Client.Truncate);
      Rose.System_Calls.Delete_Cap (Client.New_Version);
      Rose.System_Calls.Delete_Cap (Client.Commit);
      Rose.System_Calls.Delete_Cap (Client.Rollback);
      Rose.System_Calls.Delete_Cap (Client.Release);
      Rose.System_Calls.Delete_Cap (Client.Interface_Cap);
   end Forget;

   --------------------
   -- Get_Commit_Cap --
   --------------------

   function Get_Commit_Cap
     (Item : Transactional_Writable_File_Client)
      return Rose.Capabilities.Capability
   is (Item.Commit);

   -----------------------
   -- Get_Interface_Cap --
   -----------------------

   function Get_Interface_Cap
     (Item : Transactional_Writable_File_Client)
      return Rose.Capabilities.Capability
   is (Item.Interface_Cap);

   --------------------
   -- Get_Last_Error --
   --------------------

   function Get_Last_Error
      return Rose.Invocation.Invocation_Error
   is (Last_Error);

   -------------------------
   -- Get_New_Version_Cap --
   -------------------------

   function Get_New_Version_Cap
     (Item : Transactional_Writable_File_Client)
      return Rose.Capabilities.Capability
   is (Item.New_Version);

   -------------------------
   -- Get_Open_Reader_Cap --
   -------------------------

   function Get_Open_Reader_Cap
     (Item : Transactional_Writable_File_Client)
      return Rose.Capabilities.Capability
   is (Item.Open_Reader);

   ----------------------------------
   -- Get_Open_Seekable_Reader_Cap --
   ----------------------------------

   function Get_Open_Seekable_Reader_Cap
     (Item : Transactional_Writable_File_Client)
      return Rose.Capabilities.Capability
   is (Item.Open_Seekable_Reader);

   ---------------------
   -- Get_Release_Cap --
   ---------------------

   function Get_Release_Cap
     (Item : Transactional_Writable_File_Client)
      return Rose.Capabilities.Capability
   is (Item.Release);

   ----------------------
   -- Get_Rollback_Cap --
   ----------------------

   function Get_Rollback_Cap
     (Item : Transactional_Writable_File_Client)
      return Rose.Capabilities.Capability
   is (Item.Rollback);

   ------------------
   -- Get_Size_Cap --
   ------------------

   function Get_Size_Cap
     (Item : Transactional_Writable_File_Client)
      return Rose.Capabilities.Capability
   is (Item.Size);

   ----------------------
   -- Get_Truncate_Cap --
   ----------------------

   function Get_Truncate_Cap
     (Item : Transactional_Writable_File_Client)
      return Rose.Capabilities.Capability
   is (Item.Truncate);

   -------------------
   -- Get_Write_Cap --
   -------------------

   function Get_Write_Cap
     (Item : Transactional_Writable_File_Client)
      return Rose.Capabilities.Capability
   is (Item.Write);

   --------------------------
   -- Has_Commit_Operation --
   --------------------------

   function Has_Commit_Operation
     (Item : Transactional_Writable_File_Client)
      return Boolean
   is (Rose.Capabilities."/="
     (Item.Commit,
      Rose.Capabilities.Null_Capability));

   ---------------
   -- Has_Error --
   ---------------

   function Has_Error return Boolean is (Last_Error /= Rose.Invocation.OK);

   -------------------------------
   -- Has_New_Version_Operation --
   -------------------------------

   function Has_New_Version_Operation
     (Item : Transactional_Writable_File_Client)
      return Boolean
   is (Rose.Capabilities."/="
     (Item.New_Version,
      Rose.Capabilities.Null_Capability));

   -------------------------------
   -- Has_Open_Reader_Operation --
   -------------------------------

   function Has_Open_Reader_Operation
     (Item : Transactional_Writable_File_Client)
      return Boolean
   is (Rose.Capabilities."/="
     (Item.Open_Reader,
      Rose.Capabilities.Null_Capability));

   ----------------------------------------
   -- Has_Open_Seekable_Reader_Operation --
   ----------------------------------------

   function Has_Open_Seekable_Reader_Operation
     (Item : Transactional_Writable_File_Client)
      return Boolean
   is (Rose.Capabilities."/="
     (Item.Open_Seekable_Reader,
      Rose.Capabilities.Null_Capability));

   ---------------------------
   -- Has_Release_Operation --
   ---------------------------

   function Has_Release_Operation
     (Item : Transactional_Writable_File_Client)
      return Boolean
   is (Rose.Capabilities."/="
     (Item.Release,
      Rose.Capabilities.Null_Capability));

   ----------------------------
   -- Has_Rollback_Operation --
   ----------------------------

   function Has_Rollback_Operation
     (Item : Transactional_Writable_File_Client)
      return Boolean
   is (Rose.Capabilities."/="
     (Item.Rollback,
      Rose.Capabilities.Null_Capability));

   ------------------------
   -- Has_Size_Operation --
   ------------------------

   function Has_Size_Operation
     (Item : Transactional_Writable_File_Client)
      return Boolean
   is (Rose.Capabilities."/=" (Item.Size, Rose.Capabilities.Null_Capability));

   ----------------------------
   -- Has_Truncate_Operation --
   ----------------------------

   function Has_Truncate_Operation
     (Item : Transactional_Writable_File_Client)
      return Boolean
   is (Rose.Capabilities."/="
     (Item.Truncate,
      Rose.Capabilities.Null_Capability));

   -------------------------
   -- Has_Write_Operation --
   -------------------------

   function Has_Write_Operation
     (Item : Transactional_Writable_File_Client)
      return Boolean
   is (Rose.Capabilities."/=" (Item.Write, Rose.Capabilities.Null_Capability));

   -----------------
   -- New_Version --
   -----------------

   function New_Version
     (Item : Transactional_Writable_File_Client)
      return Transactional_Writable_File_Client
   is
      Params : aliased Rose.Invocation.Invocation_Record;
      use type Rose.Capabilities.Capability;
   begin
      Rose.System_Calls.Initialize_Send (Params, Item.New_Version);
      Rose.System_Calls.Receive_Caps (Params, 1);
      if Item.New_Version = Rose.Capabilities.Null_Capability then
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
         Result : Transactional_Writable_File_Client;
      begin
         Open (Result, Rose.Invocation.Sent_Cap (Params, 0));
         return Result;
      end;
   end New_Version;

   ----------
   -- Open --
   ----------

   procedure Open
     (Client        : out Transactional_Writable_File_Client;
      Interface_Cap : Rose.Capabilities.Capability)
   is
      Params     : aliased Rose.Invocation.Invocation_Record;
      Caps       : Rose.Capabilities.Capability_Array
        (1 .. Subprogram_Count) :=
        (others => Rose.Capabilities.Null_Capability);
      Index      : Natural := 0;
      First      : Natural := Natural'Last;
      Bind_Ids   : constant Rose.System_Calls.Endpoint_Id_Array :=
        (Size_Endpoint,
         Open_Reader_Endpoint,
         Open_Seekable_Reader_Endpoint,
         Write_Endpoint,
         Truncate_Endpoint,
         New_Version_Endpoint,
         Commit_Endpoint,
         Rollback_Endpoint,
         Release_Endpoint);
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
            Bind_Ids (5 .. 8),
            Caps (5 .. 8),
            Bind_Error);
      end if;
      if Bind_Error = Rose.Invocation.OK then
         Rose.System_Calls.Bind
           (Interface_Cap,
            Bind_Ids (9 .. 9),
            Caps (9 .. 9),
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
      Client.Size := Caps (Size_Index + 1);
      Client.Open_Reader := Caps (Open_Reader_Index + 1);
      Client.Open_Seekable_Reader := Caps (Open_Seekable_Reader_Index + 1);
      Client.Write := Caps (Write_Index + 1);
      Client.Truncate := Caps (Truncate_Index + 1);
      Client.New_Version := Caps (New_Version_Index + 1);
      Client.Commit := Caps (Commit_Index + 1);
      Client.Rollback := Caps (Rollback_Index + 1);
      Client.Release := Caps (Release_Index + 1);
      Client.Is_Open := Last_Error = Rose.Invocation.OK;
   end Open;

   ------------------
   -- Open_Cap_Set --
   ------------------

   procedure Open_Cap_Set
     (Client               : out Transactional_Writable_File_Client;
      Size                 : Rose.Capabilities.Capability;
      Open_Reader          : Rose.Capabilities.Capability;
      Open_Seekable_Reader : Rose.Capabilities.Capability;
      Write                : Rose.Capabilities.Capability;
      Truncate             : Rose.Capabilities.Capability;
      New_Version          : Rose.Capabilities.Capability;
      Commit               : Rose.Capabilities.Capability;
      Rollback             : Rose.Capabilities.Capability;
      Release              : Rose.Capabilities.Capability)
   is
   begin
      Client.Interface_Cap := Rose.Capabilities.Null_Capability;
      Client.Size := Size;
      Client.Open_Reader := Open_Reader;
      Client.Open_Seekable_Reader := Open_Seekable_Reader;
      Client.Write := Write;
      Client.Truncate := Truncate;
      Client.New_Version := New_Version;
      Client.Commit := Commit;
      Client.Rollback := Rollback;
      Client.Release := Release;
      Client.Is_Open := True;
   end Open_Cap_Set;

   -----------------
   -- Open_Reader --
   -----------------

   function Open_Reader
     (Item : Transactional_Writable_File_Client)
      return Rose.Interfaces.File_Reader.Client.File_Reader_Client
   is
      Params : aliased Rose.Invocation.Invocation_Record;
      use type Rose.Capabilities.Capability;
   begin
      Rose.System_Calls.Initialize_Send (Params, Item.Open_Reader);
      Rose.System_Calls.Receive_Caps (Params, 1);
      if Item.Open_Reader = Rose.Capabilities.Null_Capability then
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
         Result : Rose.Interfaces.File_Reader.Client.File_Reader_Client;
      begin
         Rose.Interfaces.File_Reader.Client.Open
           (Result,
            Rose.Invocation.Sent_Cap (Params, 0));
         return Result;
      end;
   end Open_Reader;

   --------------------------
   -- Open_Seekable_Reader --
   --------------------------

   function Open_Seekable_Reader
     (Item : Transactional_Writable_File_Client)
      return
        Rose.Interfaces.Seekable_File_Reader.Client.Seekable_File_Reader_Client
   is
      Params : aliased Rose.Invocation.Invocation_Record;
      use type Rose.Capabilities.Capability;
   begin
      Rose.System_Calls.Initialize_Send (Params, Item.Open_Seekable_Reader);
      Rose.System_Calls.Receive_Caps (Params, 1);
      if Item.Open_Seekable_Reader = Rose.Capabilities.Null_Capability then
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
         Result : Rose.Interfaces.Seekable_File_Reader.Client
           .Seekable_File_Reader_Client;
      begin
         Rose.Interfaces.Seekable_File_Reader.Client.Open
           (Result,
            Rose.Invocation.Sent_Cap (Params, 0));
         return Result;
      end;
   end Open_Seekable_Reader;

   -------------
   -- Release --
   -------------

   procedure Release (Item : Transactional_Writable_File_Client) is
      Params : aliased Rose.Invocation.Invocation_Record;
      use type Rose.Capabilities.Capability;
   begin
      Rose.System_Calls.Initialize_Send (Params, Item.Release);
      if Item.Release = Rose.Capabilities.Null_Capability then
         Params.Control.Flags (Rose.Invocation.Error) := True;
         Params.Control.Error := Rose.Invocation.Invalid_Operation;
      else
         Rose.System_Calls.Invoke_Capability (Params);
      end if;
      Last_Error := Rose.Invocation.OK;
      if Params.Control.Flags (Rose.Invocation.Error) then
         Last_Error := Params.Control.Error;
      end if;
   end Release;

   --------------
   -- Rollback --
   --------------

   procedure Rollback (Item : Transactional_Writable_File_Client) is
      Params : aliased Rose.Invocation.Invocation_Record;
      use type Rose.Capabilities.Capability;
   begin
      Rose.System_Calls.Initialize_Send (Params, Item.Rollback);
      if Item.Rollback = Rose.Capabilities.Null_Capability then
         Params.Control.Flags (Rose.Invocation.Error) := True;
         Params.Control.Error := Rose.Invocation.Invalid_Operation;
      else
         Rose.System_Calls.Invoke_Capability (Params);
      end if;
      Last_Error := Rose.Invocation.OK;
      if Params.Control.Flags (Rose.Invocation.Error) then
         Last_Error := Params.Control.Error;
      end if;
   end Rollback;

   ----------
   -- Size --
   ----------

   function Size
     (Item : Transactional_Writable_File_Client)
      return System.Storage_Elements.Storage_Count
   is
      Params : aliased Rose.Invocation.Invocation_Record;
      use type Rose.Capabilities.Capability;
   begin
      Rose.System_Calls.Initialize_Send (Params, Item.Size);
      Rose.System_Calls.Receive_Words (Params, 1);
      if Item.Size = Rose.Capabilities.Null_Capability then
         Params.Control.Flags (Rose.Invocation.Error) := True;
         Params.Control.Error := Rose.Invocation.Invalid_Operation;
      else
         Rose.System_Calls.Invoke_Capability (Params);
      end if;
      Last_Error := Rose.Invocation.OK;
      if Params.Control.Flags (Rose.Invocation.Error) then
         Last_Error := Params.Control.Error;
      end if;
      return System.Storage_Elements.Storage_Count
        (Rose.System_Calls.Get_Word (Params, 0));
   end Size;

   --------------
   -- Truncate --
   --------------

   procedure Truncate
     (Item : Transactional_Writable_File_Client;
      Size : System.Storage_Elements.Storage_Count)
   is
      Params : aliased Rose.Invocation.Invocation_Record;
      use type Rose.Capabilities.Capability;
   begin
      Rose.System_Calls.Initialize_Send (Params, Item.Truncate);
      Rose.System_Calls.Send_Storage_Offset (Params, Size);
      if Item.Truncate = Rose.Capabilities.Null_Capability then
         Params.Control.Flags (Rose.Invocation.Error) := True;
         Params.Control.Error := Rose.Invocation.Invalid_Operation;
      else
         Rose.System_Calls.Invoke_Capability (Params);
      end if;
      Last_Error := Rose.Invocation.OK;
      if Params.Control.Flags (Rose.Invocation.Error) then
         Last_Error := Params.Control.Error;
      end if;
   end Truncate;

   -----------
   -- Write --
   -----------

   procedure Write
     (Item   : Transactional_Writable_File_Client;
      Buffer : System.Storage_Elements.Storage_Array)
   is
      Params : aliased Rose.Invocation.Invocation_Record;
      use type Rose.Capabilities.Capability;
   begin
      Rose.System_Calls.Initialize_Send (Params, Item.Write);
      Rose.System_Calls.Send_Storage_Array (Params, Buffer, False);
      if Item.Write = Rose.Capabilities.Null_Capability then
         Params.Control.Flags (Rose.Invocation.Error) := True;
         Params.Control.Error := Rose.Invocation.Invalid_Operation;
      else
         Rose.System_Calls.Invoke_Capability (Params);
      end if;
      Last_Error := Rose.Invocation.OK;
      if Params.Control.Flags (Rose.Invocation.Error) then
         Last_Error := Params.Control.Error;
      end if;
   end Write;

end Rose.Interfaces.Transactional_Writable_File.Client;
