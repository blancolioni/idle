with Rose.System_Calls;

package body Rose.Interfaces.Directory.Client is

   use type Rose.Invocation.Invocation_Error;

   Last_Error : Rose.Invocation.Invocation_Error := Rose.Invocation.OK;

   -----------
   -- Close --
   -----------

   procedure Close (Client : in out Directory_Client) is
   begin
      Client.Is_Open := False;
      Rose.System_Calls.Delete_Cap (Client.Directory_Entry_Count);
      Rose.System_Calls.Delete_Cap (Client.Directory_Entry_Name);
      Rose.System_Calls.Delete_Cap (Client.Directory_Entry_Kind);
      Rose.System_Calls.Delete_Cap (Client.Directory_Entry_Size);
      Rose.System_Calls.Delete_Cap (Client.Find_Entry);
      Rose.System_Calls.Delete_Cap (Client.Get_Ordinary_File);
      Rose.System_Calls.Delete_Cap (Client.Get_Directory);
      Rose.System_Calls.Delete_Cap (Client.Interface_Cap);
   end Close;

   ---------------------------
   -- Directory_Entry_Count --
   ---------------------------

   function Directory_Entry_Count (Item : Directory_Client) return Natural is
      Params : aliased Rose.Invocation.Invocation_Record;
      use type Rose.Capabilities.Capability;
   begin
      Rose.System_Calls.Initialize_Send (Params, Item.Directory_Entry_Count);
      Rose.System_Calls.Receive_Words (Params, 1);
      if Item.Directory_Entry_Count = Rose.Capabilities.Null_Capability then
         Params.Control.Flags (Rose.Invocation.Error) := True;
         Params.Control.Error := Rose.Invocation.Invalid_Operation;
      else
         Rose.System_Calls.Invoke_Capability (Params);
      end if;
      Last_Error := Rose.Invocation.OK;
      if Params.Control.Flags (Rose.Invocation.Error) then
         Last_Error := Params.Control.Error;
      end if;
      return Natural (Rose.System_Calls.Get_Word (Params, 0));
   end Directory_Entry_Count;

   --------------------------
   -- Directory_Entry_Kind --
   --------------------------

   function Directory_Entry_Kind
     (Item  : Directory_Client;
      Index : Positive)
      return Rose.Interfaces.Directory.File_Kind
   is
      Params : aliased Rose.Invocation.Invocation_Record;
      use type Rose.Capabilities.Capability;
   begin
      Rose.System_Calls.Initialize_Send (Params, Item.Directory_Entry_Kind);
      Rose.System_Calls.Send_Word (Params, Index);
      Rose.System_Calls.Receive_Words (Params, 1);
      if Item.Directory_Entry_Kind = Rose.Capabilities.Null_Capability then
         Params.Control.Flags (Rose.Invocation.Error) := True;
         Params.Control.Error := Rose.Invocation.Invalid_Operation;
      else
         Rose.System_Calls.Invoke_Capability (Params);
      end if;
      Last_Error := Rose.Invocation.OK;
      if Params.Control.Flags (Rose.Invocation.Error) then
         Last_Error := Params.Control.Error;
      end if;
      return Rose.Interfaces.Directory.File_Kind'Val
        (Rose.System_Calls.Get_Word (Params, 0));
   end Directory_Entry_Kind;

   --------------------------
   -- Directory_Entry_Name --
   --------------------------

   procedure Directory_Entry_Name
     (Item   : Directory_Client;
      Index  : Positive;
      Result : out String;
      Last   : out Natural)
   is
      Params : aliased Rose.Invocation.Invocation_Record;
      use type Rose.Capabilities.Capability;
   begin
      Rose.System_Calls.Initialize_Send (Params, Item.Directory_Entry_Name);
      Rose.System_Calls.Send_Word (Params, Index);
      Rose.System_Calls.Receive_Words (Params, 1);
      Rose.System_Calls.Receive_Buffer (Params);
      if Item.Directory_Entry_Name = Rose.Capabilities.Null_Capability then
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
   end Directory_Entry_Name;

   --------------------------
   -- Directory_Entry_Size --
   --------------------------

   function Directory_Entry_Size
     (Item  : Directory_Client;
      Index : Positive)
      return System.Storage_Elements.Storage_Count
   is
      Params : aliased Rose.Invocation.Invocation_Record;
      use type Rose.Capabilities.Capability;
   begin
      Rose.System_Calls.Initialize_Send (Params, Item.Directory_Entry_Size);
      Rose.System_Calls.Send_Word (Params, Index);
      Rose.System_Calls.Receive_Words (Params, 1);
      if Item.Directory_Entry_Size = Rose.Capabilities.Null_Capability then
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
   end Directory_Entry_Size;

   ----------------
   -- Find_Entry --
   ----------------

   function Find_Entry
     (Item : Directory_Client;
      Name : String)
      return Natural
   is
      Params : aliased Rose.Invocation.Invocation_Record;
      use type Rose.Capabilities.Capability;
   begin
      Rose.System_Calls.Initialize_Send (Params, Item.Find_Entry);
      Rose.System_Calls.Send_Text (Params, Name);
      Rose.System_Calls.Receive_Words (Params, 1);
      if Item.Find_Entry = Rose.Capabilities.Null_Capability then
         Params.Control.Flags (Rose.Invocation.Error) := True;
         Params.Control.Error := Rose.Invocation.Invalid_Operation;
      else
         Rose.System_Calls.Invoke_Capability (Params);
      end if;
      Last_Error := Rose.Invocation.OK;
      if Params.Control.Flags (Rose.Invocation.Error) then
         Last_Error := Params.Control.Error;
      end if;
      return Natural (Rose.System_Calls.Get_Word (Params, 0));
   end Find_Entry;

   -------------------
   -- Get_Directory --
   -------------------

   function Get_Directory
     (Item  : Directory_Client;
      Index : Positive)
      return Directory_Client
   is
      Params : aliased Rose.Invocation.Invocation_Record;
      use type Rose.Capabilities.Capability;
   begin
      Rose.System_Calls.Initialize_Send (Params, Item.Get_Directory);
      Rose.System_Calls.Send_Word (Params, Index);
      Rose.System_Calls.Receive_Caps (Params, 1);
      if Item.Get_Directory = Rose.Capabilities.Null_Capability then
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
         Result : Directory_Client;
      begin
         Open (Result, Rose.Invocation.Sent_Cap (Params, 0));
         return Result;
      end;
   end Get_Directory;

   -----------------------------------
   -- Get_Directory_Entry_Count_Cap --
   -----------------------------------

   function Get_Directory_Entry_Count_Cap
     (Item : Directory_Client)
      return Rose.Capabilities.Capability
   is (Item.Directory_Entry_Count);

   ----------------------------------
   -- Get_Directory_Entry_Kind_Cap --
   ----------------------------------

   function Get_Directory_Entry_Kind_Cap
     (Item : Directory_Client)
      return Rose.Capabilities.Capability
   is (Item.Directory_Entry_Kind);

   ----------------------------------
   -- Get_Directory_Entry_Name_Cap --
   ----------------------------------

   function Get_Directory_Entry_Name_Cap
     (Item : Directory_Client)
      return Rose.Capabilities.Capability
   is (Item.Directory_Entry_Name);

   ----------------------------------
   -- Get_Directory_Entry_Size_Cap --
   ----------------------------------

   function Get_Directory_Entry_Size_Cap
     (Item : Directory_Client)
      return Rose.Capabilities.Capability
   is (Item.Directory_Entry_Size);

   ------------------------
   -- Get_Find_Entry_Cap --
   ------------------------

   function Get_Find_Entry_Cap
     (Item : Directory_Client)
      return Rose.Capabilities.Capability
   is (Item.Find_Entry);

   ---------------------------
   -- Get_Get_Directory_Cap --
   ---------------------------

   function Get_Get_Directory_Cap
     (Item : Directory_Client)
      return Rose.Capabilities.Capability
   is (Item.Get_Directory);

   -------------------------------
   -- Get_Get_Ordinary_File_Cap --
   -------------------------------

   function Get_Get_Ordinary_File_Cap
     (Item : Directory_Client)
      return Rose.Capabilities.Capability
   is (Item.Get_Ordinary_File);

   -----------------------
   -- Get_Interface_Cap --
   -----------------------

   function Get_Interface_Cap
     (Item : Directory_Client)
      return Rose.Capabilities.Capability
   is (Item.Interface_Cap);

   --------------------
   -- Get_Last_Error --
   --------------------

   function Get_Last_Error
      return Rose.Invocation.Invocation_Error
   is (Last_Error);

   -----------------------
   -- Get_Ordinary_File --
   -----------------------

   function Get_Ordinary_File
     (Item  : Directory_Client;
      Index : Positive)
      return Rose.Interfaces.File.Client.File_Client
   is
      Params : aliased Rose.Invocation.Invocation_Record;
      use type Rose.Capabilities.Capability;
   begin
      Rose.System_Calls.Initialize_Send (Params, Item.Get_Ordinary_File);
      Rose.System_Calls.Send_Word (Params, Index);
      Rose.System_Calls.Receive_Caps (Params, 1);
      if Item.Get_Ordinary_File = Rose.Capabilities.Null_Capability then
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
         Result : Rose.Interfaces.File.Client.File_Client;
      begin
         Rose.Interfaces.File.Client.Open
           (Result,
            Rose.Invocation.Sent_Cap (Params, 0));
         return Result;
      end;
   end Get_Ordinary_File;

   -----------------------------------------
   -- Has_Directory_Entry_Count_Operation --
   -----------------------------------------

   function Has_Directory_Entry_Count_Operation
     (Item : Directory_Client)
      return Boolean
   is (Rose.Capabilities."/="
     (Item.Directory_Entry_Count,
      Rose.Capabilities.Null_Capability));

   ----------------------------------------
   -- Has_Directory_Entry_Kind_Operation --
   ----------------------------------------

   function Has_Directory_Entry_Kind_Operation
     (Item : Directory_Client)
      return Boolean
   is (Rose.Capabilities."/="
     (Item.Directory_Entry_Kind,
      Rose.Capabilities.Null_Capability));

   ----------------------------------------
   -- Has_Directory_Entry_Name_Operation --
   ----------------------------------------

   function Has_Directory_Entry_Name_Operation
     (Item : Directory_Client)
      return Boolean
   is (Rose.Capabilities."/="
     (Item.Directory_Entry_Name,
      Rose.Capabilities.Null_Capability));

   ----------------------------------------
   -- Has_Directory_Entry_Size_Operation --
   ----------------------------------------

   function Has_Directory_Entry_Size_Operation
     (Item : Directory_Client)
      return Boolean
   is (Rose.Capabilities."/="
     (Item.Directory_Entry_Size,
      Rose.Capabilities.Null_Capability));

   ---------------
   -- Has_Error --
   ---------------

   function Has_Error return Boolean is (Last_Error /= Rose.Invocation.OK);

   ------------------------------
   -- Has_Find_Entry_Operation --
   ------------------------------

   function Has_Find_Entry_Operation
     (Item : Directory_Client)
      return Boolean
   is (Rose.Capabilities."/="
     (Item.Find_Entry,
      Rose.Capabilities.Null_Capability));

   ---------------------------------
   -- Has_Get_Directory_Operation --
   ---------------------------------

   function Has_Get_Directory_Operation
     (Item : Directory_Client)
      return Boolean
   is (Rose.Capabilities."/="
     (Item.Get_Directory,
      Rose.Capabilities.Null_Capability));

   -------------------------------------
   -- Has_Get_Ordinary_File_Operation --
   -------------------------------------

   function Has_Get_Ordinary_File_Operation
     (Item : Directory_Client)
      return Boolean
   is (Rose.Capabilities."/="
     (Item.Get_Ordinary_File,
      Rose.Capabilities.Null_Capability));

   ----------
   -- Open --
   ----------

   procedure Open
     (Client        : out Directory_Client;
      Interface_Cap : Rose.Capabilities.Capability)
   is
      Params     : aliased Rose.Invocation.Invocation_Record;
      Caps       : Rose.Capabilities.Capability_Array
        (1 .. Subprogram_Count) :=
        (others => Rose.Capabilities.Null_Capability);
      Index      : Natural := 0;
      First      : Natural := Natural'Last;
      Bind_Ids   : constant Rose.System_Calls.Endpoint_Id_Array :=
        (Directory_Entry_Count_Endpoint,
         Directory_Entry_Name_Endpoint,
         Directory_Entry_Kind_Endpoint,
         Directory_Entry_Size_Endpoint,
         Find_Entry_Endpoint,
         Get_Ordinary_File_Endpoint,
         Get_Directory_Endpoint);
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
            Bind_Ids (5 .. 7),
            Caps (5 .. 7),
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
      Client.Directory_Entry_Count := Caps (Directory_Entry_Count_Index + 1);
      Client.Directory_Entry_Name := Caps (Directory_Entry_Name_Index + 1);
      Client.Directory_Entry_Kind := Caps (Directory_Entry_Kind_Index + 1);
      Client.Directory_Entry_Size := Caps (Directory_Entry_Size_Index + 1);
      Client.Find_Entry := Caps (Find_Entry_Index + 1);
      Client.Get_Ordinary_File := Caps (Get_Ordinary_File_Index + 1);
      Client.Get_Directory := Caps (Get_Directory_Index + 1);
      Client.Is_Open := Last_Error = Rose.Invocation.OK;
   end Open;

   ------------------
   -- Open_Cap_Set --
   ------------------

   procedure Open_Cap_Set
     (Client                : out Directory_Client;
      Directory_Entry_Count : Rose.Capabilities.Capability;
      Directory_Entry_Name  : Rose.Capabilities.Capability;
      Directory_Entry_Kind  : Rose.Capabilities.Capability;
      Directory_Entry_Size  : Rose.Capabilities.Capability;
      Find_Entry            : Rose.Capabilities.Capability;
      Get_Ordinary_File     : Rose.Capabilities.Capability;
      Get_Directory         : Rose.Capabilities.Capability)
   is
   begin
      Client.Interface_Cap := Rose.Capabilities.Null_Capability;
      Client.Directory_Entry_Count := Directory_Entry_Count;
      Client.Directory_Entry_Name := Directory_Entry_Name;
      Client.Directory_Entry_Kind := Directory_Entry_Kind;
      Client.Directory_Entry_Size := Directory_Entry_Size;
      Client.Find_Entry := Find_Entry;
      Client.Get_Ordinary_File := Get_Ordinary_File;
      Client.Get_Directory := Get_Directory;
      Client.Is_Open := True;
   end Open_Cap_Set;

end Rose.Interfaces.Directory.Client;
