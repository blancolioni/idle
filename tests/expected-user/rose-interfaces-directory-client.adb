with Rose.Interfaces.File.Client;
with Rose.Interfaces.Objects;
with Rose.Invocation;
with Rose.System_Calls;
with Rose.System_Calls.Reasons;

package body Rose.Interfaces.Directory.Client is

   use type Rose.Invocation.Invocation_Error;

   procedure Load (Item : in out Directory_Client);

   -----------
   -- Close --
   -----------

   procedure Close (Client : in out Directory_Client) is
   begin
      if Client.Is_Open then
         Rose.System_Calls.Delete_Cap (Client.Directory_Entry_Count);
         Rose.System_Calls.Delete_Cap (Client.Directory_Entry_Name);
         Rose.System_Calls.Delete_Cap (Client.Directory_Entry_Kind);
         Rose.System_Calls.Delete_Cap (Client.Directory_Entry_Size);
         Rose.System_Calls.Delete_Cap (Client.Find_Entry);
         Rose.System_Calls.Delete_Cap (Client.Get_Ordinary_File);
         Rose.System_Calls.Delete_Cap (Client.Get_Directory);
      end if;
      Client.Is_Open := False;
      Rose.System_Calls.Delete_Cap (Client.Interface_Cap);
   end Close;

   -------------------
   -- Directory_Cap --
   -------------------

   overriding function Directory_Cap
     (Item : in out Directory_Client)
      return Rose.Capabilities.Capability
   is (Item.Interface_Cap);

   ---------------------------
   -- Directory_Entry_Count --
   ---------------------------

   overriding function Directory_Entry_Count
     (Item : in out Directory_Client)
      return Natural
   is
      Params : aliased Rose.Invocation.Invocation_Record;
      use type Rose.Capabilities.Capability;
   begin
      if not Item.Is_Open then
         Load (Item);
      end if;
      Rose.System_Calls.Initialize_Send (Params, Item.Directory_Entry_Count);
      Rose.System_Calls.Receive_Words (Params, 1);
      if Item.Directory_Entry_Count = Rose.Capabilities.Null_Capability then
         Params.Control.Flags (Rose.Invocation.Error) := True;
         Params.Control.Error := Rose.Invocation.Invalid_Operation;
      else
         Rose.System_Calls.Invoke_Capability (Params);
      end if;
      if Params.Control.Flags (Rose.Invocation.Error)
        and then Params.Control.Error = Rose.Invocation.Interrupted
      then
         raise Rose.Interfaces.Objects.Interrupted
           with "Directory.Directory_Entry_Count";
      end if;
      if Params.Control.Flags (Rose.Invocation.Error) then
         raise Rose.Interfaces.Objects.Invocation_Error
           with Rose.System_Calls.Reasons.Failure_Message
             ("Directory.Directory_Entry_Count",
              Params);
      end if;
      return Natural (Rose.System_Calls.Get_Word (Params, 0));
   end Directory_Entry_Count;

   --------------------------
   -- Directory_Entry_Kind --
   --------------------------

   overriding function Directory_Entry_Kind
     (Item  : in out Directory_Client;
      Index : Positive)
      return Rose.Interfaces.Directory.File_Kind
   is
      Params : aliased Rose.Invocation.Invocation_Record;
      use type Rose.Capabilities.Capability;
   begin
      if not Item.Is_Open then
         Load (Item);
      end if;
      Rose.System_Calls.Initialize_Send (Params, Item.Directory_Entry_Kind);
      Rose.System_Calls.Send_Word (Params, Index);
      Rose.System_Calls.Receive_Words (Params, 1);
      if Item.Directory_Entry_Kind = Rose.Capabilities.Null_Capability then
         Params.Control.Flags (Rose.Invocation.Error) := True;
         Params.Control.Error := Rose.Invocation.Invalid_Operation;
      else
         Rose.System_Calls.Invoke_Capability (Params);
      end if;
      if Params.Control.Flags (Rose.Invocation.Error)
        and then Params.Control.Error = Rose.Invocation.Interrupted
      then
         raise Rose.Interfaces.Objects.Interrupted
           with "Directory.Directory_Entry_Kind";
      end if;
      if Params.Control.Flags (Rose.Invocation.Error) then
         raise Rose.Interfaces.Objects.Invocation_Error
           with Rose.System_Calls.Reasons.Failure_Message
             ("Directory.Directory_Entry_Kind",
              Params);
      end if;
      return Rose.Interfaces.Directory.File_Kind'Val
        (Rose.System_Calls.Get_Word (Params, 0));
   end Directory_Entry_Kind;

   --------------------------
   -- Directory_Entry_Name --
   --------------------------

   overriding function Directory_Entry_Name
     (Item  : in out Directory_Client;
      Index : Positive)
      return String
   is
      Params : aliased Rose.Invocation.Invocation_Record;
      use type Rose.Capabilities.Capability;
   begin
      if not Item.Is_Open then
         Load (Item);
      end if;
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
      if Params.Control.Flags (Rose.Invocation.Error)
        and then Params.Control.Error = Rose.Invocation.Interrupted
      then
         raise Rose.Interfaces.Objects.Interrupted
           with "Directory.Directory_Entry_Name";
      end if;
      if Params.Control.Flags (Rose.Invocation.Error) then
         raise Rose.Interfaces.Objects.Invocation_Error
           with Rose.System_Calls.Reasons.Failure_Message
             ("Directory.Directory_Entry_Name",
              Params);
      end if;
      declare
         Result : String
           (1 .. Natural (Rose.System_Calls.Get_Word_32 (Params, 0)));
         Last   : Natural;
      begin
         Rose.System_Calls.Copy_Text (Params, Result'Length, Result, Last);
         return Result (1 .. Last);
      end;
   end Directory_Entry_Name;

   --------------------------
   -- Directory_Entry_Size --
   --------------------------

   overriding function Directory_Entry_Size
     (Item  : in out Directory_Client;
      Index : Positive)
      return System.Storage_Elements.Storage_Count
   is
      Params : aliased Rose.Invocation.Invocation_Record;
      use type Rose.Capabilities.Capability;
   begin
      if not Item.Is_Open then
         Load (Item);
      end if;
      Rose.System_Calls.Initialize_Send (Params, Item.Directory_Entry_Size);
      Rose.System_Calls.Send_Word (Params, Index);
      Rose.System_Calls.Receive_Words (Params, 1);
      if Item.Directory_Entry_Size = Rose.Capabilities.Null_Capability then
         Params.Control.Flags (Rose.Invocation.Error) := True;
         Params.Control.Error := Rose.Invocation.Invalid_Operation;
      else
         Rose.System_Calls.Invoke_Capability (Params);
      end if;
      if Params.Control.Flags (Rose.Invocation.Error)
        and then Params.Control.Error = Rose.Invocation.Interrupted
      then
         raise Rose.Interfaces.Objects.Interrupted
           with "Directory.Directory_Entry_Size";
      end if;
      if Params.Control.Flags (Rose.Invocation.Error) then
         raise Rose.Interfaces.Objects.Invocation_Error
           with Rose.System_Calls.Reasons.Failure_Message
             ("Directory.Directory_Entry_Size",
              Params);
      end if;
      return System.Storage_Elements.Storage_Count
        (Rose.System_Calls.Get_Word (Params, 0));
   end Directory_Entry_Size;

   ----------------
   -- Find_Entry --
   ----------------

   overriding function Find_Entry
     (Item : in out Directory_Client;
      Name : String)
      return Natural
   is
      Params : aliased Rose.Invocation.Invocation_Record;
      use type Rose.Capabilities.Capability;
   begin
      if not Item.Is_Open then
         Load (Item);
      end if;
      Rose.System_Calls.Initialize_Send (Params, Item.Find_Entry);
      Rose.System_Calls.Send_Text (Params, Name);
      Rose.System_Calls.Receive_Words (Params, 1);
      if Item.Find_Entry = Rose.Capabilities.Null_Capability then
         Params.Control.Flags (Rose.Invocation.Error) := True;
         Params.Control.Error := Rose.Invocation.Invalid_Operation;
      else
         Rose.System_Calls.Invoke_Capability (Params);
      end if;
      if Params.Control.Flags (Rose.Invocation.Error)
        and then Params.Control.Error = Rose.Invocation.Interrupted
      then
         raise Rose.Interfaces.Objects.Interrupted with "Directory.Find_Entry";
      end if;
      if Params.Control.Flags (Rose.Invocation.Error) then
         raise Rose.Interfaces.Objects.Invocation_Error
           with Rose.System_Calls.Reasons.Failure_Message
             ("Directory.Find_Entry",
              Params);
      end if;
      return Natural (Rose.System_Calls.Get_Word (Params, 0));
   end Find_Entry;

   --------------
   -- From_Cap --
   --------------

   function From_Cap
     (Cap : Rose.Capabilities.Capability)
      return Directory_Client
   is (Directory_Client'(Interface_Cap => Cap, others => <>));

   -------------------
   -- Get_Directory --
   -------------------

   overriding function Get_Directory
     (Item  : in out Directory_Client;
      Index : Positive)
      return Rose.Interfaces.Directory.Directory_Object'Class
   is
      Params : aliased Rose.Invocation.Invocation_Record;
      use type Rose.Capabilities.Capability;
   begin
      if not Item.Is_Open then
         Load (Item);
      end if;
      Rose.System_Calls.Initialize_Send (Params, Item.Get_Directory);
      Rose.System_Calls.Send_Word (Params, Index);
      Rose.System_Calls.Receive_Caps (Params, 1);
      if Item.Get_Directory = Rose.Capabilities.Null_Capability then
         Params.Control.Flags (Rose.Invocation.Error) := True;
         Params.Control.Error := Rose.Invocation.Invalid_Operation;
      else
         Rose.System_Calls.Invoke_Capability (Params);
      end if;
      if Params.Control.Flags (Rose.Invocation.Error)
        and then Params.Control.Error = Rose.Invocation.Interrupted
      then
         raise Rose.Interfaces.Objects.Interrupted
           with "Directory.Get_Directory";
      end if;
      if Params.Control.Flags (Rose.Invocation.Error) then
         raise Rose.Interfaces.Objects.Invocation_Error
           with Rose.System_Calls.Reasons.Failure_Message
             ("Directory.Get_Directory",
              Params);
      end if;
      return From_Cap (Rose.Invocation.Sent_Cap (Params, 0));
   end Get_Directory;

   -----------------------------------
   -- Get_Directory_Entry_Count_Cap --
   -----------------------------------

   function Get_Directory_Entry_Count_Cap
     (Item : in out Directory_Client)
      return Rose.Capabilities.Capability
   is
   begin
      if not Item.Is_Open then
         Load (Item);
      end if;
      return Item.Directory_Entry_Count;
   end Get_Directory_Entry_Count_Cap;

   ----------------------------------
   -- Get_Directory_Entry_Kind_Cap --
   ----------------------------------

   function Get_Directory_Entry_Kind_Cap
     (Item : in out Directory_Client)
      return Rose.Capabilities.Capability
   is
   begin
      if not Item.Is_Open then
         Load (Item);
      end if;
      return Item.Directory_Entry_Kind;
   end Get_Directory_Entry_Kind_Cap;

   ----------------------------------
   -- Get_Directory_Entry_Name_Cap --
   ----------------------------------

   function Get_Directory_Entry_Name_Cap
     (Item : in out Directory_Client)
      return Rose.Capabilities.Capability
   is
   begin
      if not Item.Is_Open then
         Load (Item);
      end if;
      return Item.Directory_Entry_Name;
   end Get_Directory_Entry_Name_Cap;

   ----------------------------------
   -- Get_Directory_Entry_Size_Cap --
   ----------------------------------

   function Get_Directory_Entry_Size_Cap
     (Item : in out Directory_Client)
      return Rose.Capabilities.Capability
   is
   begin
      if not Item.Is_Open then
         Load (Item);
      end if;
      return Item.Directory_Entry_Size;
   end Get_Directory_Entry_Size_Cap;

   ------------------------
   -- Get_Find_Entry_Cap --
   ------------------------

   function Get_Find_Entry_Cap
     (Item : in out Directory_Client)
      return Rose.Capabilities.Capability
   is
   begin
      if not Item.Is_Open then
         Load (Item);
      end if;
      return Item.Find_Entry;
   end Get_Find_Entry_Cap;

   ---------------------------
   -- Get_Get_Directory_Cap --
   ---------------------------

   function Get_Get_Directory_Cap
     (Item : in out Directory_Client)
      return Rose.Capabilities.Capability
   is
   begin
      if not Item.Is_Open then
         Load (Item);
      end if;
      return Item.Get_Directory;
   end Get_Get_Directory_Cap;

   -------------------------------
   -- Get_Get_Ordinary_File_Cap --
   -------------------------------

   function Get_Get_Ordinary_File_Cap
     (Item : in out Directory_Client)
      return Rose.Capabilities.Capability
   is
   begin
      if not Item.Is_Open then
         Load (Item);
      end if;
      return Item.Get_Ordinary_File;
   end Get_Get_Ordinary_File_Cap;

   -----------------------
   -- Get_Interface_Cap --
   -----------------------

   function Get_Interface_Cap
     (Item : Directory_Client)
      return Rose.Capabilities.Capability
   is (Item.Interface_Cap);

   -----------------------
   -- Get_Ordinary_File --
   -----------------------

   overriding function Get_Ordinary_File
     (Item  : in out Directory_Client;
      Index : Positive)
      return Rose.Interfaces.File.File_Object'Class
   is
      Params : aliased Rose.Invocation.Invocation_Record;
      use type Rose.Capabilities.Capability;
   begin
      if not Item.Is_Open then
         Load (Item);
      end if;
      Rose.System_Calls.Initialize_Send (Params, Item.Get_Ordinary_File);
      Rose.System_Calls.Send_Word (Params, Index);
      Rose.System_Calls.Receive_Caps (Params, 1);
      if Item.Get_Ordinary_File = Rose.Capabilities.Null_Capability then
         Params.Control.Flags (Rose.Invocation.Error) := True;
         Params.Control.Error := Rose.Invocation.Invalid_Operation;
      else
         Rose.System_Calls.Invoke_Capability (Params);
      end if;
      if Params.Control.Flags (Rose.Invocation.Error)
        and then Params.Control.Error = Rose.Invocation.Interrupted
      then
         raise Rose.Interfaces.Objects.Interrupted
           with "Directory.Get_Ordinary_File";
      end if;
      if Params.Control.Flags (Rose.Invocation.Error) then
         raise Rose.Interfaces.Objects.Invocation_Error
           with Rose.System_Calls.Reasons.Failure_Message
             ("Directory.Get_Ordinary_File",
              Params);
      end if;
      return Rose.Interfaces.File.Client.From_Cap
        (Rose.Invocation.Sent_Cap (Params, 0));
   end Get_Ordinary_File;

   -----------------------------------------
   -- Has_Directory_Entry_Count_Operation --
   -----------------------------------------

   function Has_Directory_Entry_Count_Operation
     (Item : in out Directory_Client)
      return Boolean
   is
   begin
      if not Item.Is_Open then
         Load (Item);
      end if;
      return Rose.Capabilities."/="
        (Item.Directory_Entry_Count,
         Rose.Capabilities.Null_Capability);
   end Has_Directory_Entry_Count_Operation;

   ----------------------------------------
   -- Has_Directory_Entry_Kind_Operation --
   ----------------------------------------

   function Has_Directory_Entry_Kind_Operation
     (Item : in out Directory_Client)
      return Boolean
   is
   begin
      if not Item.Is_Open then
         Load (Item);
      end if;
      return Rose.Capabilities."/="
        (Item.Directory_Entry_Kind,
         Rose.Capabilities.Null_Capability);
   end Has_Directory_Entry_Kind_Operation;

   ----------------------------------------
   -- Has_Directory_Entry_Name_Operation --
   ----------------------------------------

   function Has_Directory_Entry_Name_Operation
     (Item : in out Directory_Client)
      return Boolean
   is
   begin
      if not Item.Is_Open then
         Load (Item);
      end if;
      return Rose.Capabilities."/="
        (Item.Directory_Entry_Name,
         Rose.Capabilities.Null_Capability);
   end Has_Directory_Entry_Name_Operation;

   ----------------------------------------
   -- Has_Directory_Entry_Size_Operation --
   ----------------------------------------

   function Has_Directory_Entry_Size_Operation
     (Item : in out Directory_Client)
      return Boolean
   is
   begin
      if not Item.Is_Open then
         Load (Item);
      end if;
      return Rose.Capabilities."/="
        (Item.Directory_Entry_Size,
         Rose.Capabilities.Null_Capability);
   end Has_Directory_Entry_Size_Operation;

   ------------------------------
   -- Has_Find_Entry_Operation --
   ------------------------------

   function Has_Find_Entry_Operation
     (Item : in out Directory_Client)
      return Boolean
   is
   begin
      if not Item.Is_Open then
         Load (Item);
      end if;
      return Rose.Capabilities."/="
        (Item.Find_Entry,
         Rose.Capabilities.Null_Capability);
   end Has_Find_Entry_Operation;

   ---------------------------------
   -- Has_Get_Directory_Operation --
   ---------------------------------

   function Has_Get_Directory_Operation
     (Item : in out Directory_Client)
      return Boolean
   is
   begin
      if not Item.Is_Open then
         Load (Item);
      end if;
      return Rose.Capabilities."/="
        (Item.Get_Directory,
         Rose.Capabilities.Null_Capability);
   end Has_Get_Directory_Operation;

   -------------------------------------
   -- Has_Get_Ordinary_File_Operation --
   -------------------------------------

   function Has_Get_Ordinary_File_Operation
     (Item : in out Directory_Client)
      return Boolean
   is
   begin
      if not Item.Is_Open then
         Load (Item);
      end if;
      return Rose.Capabilities."/="
        (Item.Get_Ordinary_File,
         Rose.Capabilities.Null_Capability);
   end Has_Get_Ordinary_File_Operation;

   ----------
   -- Load --
   ----------

   procedure Load (Item : in out Directory_Client) is
      Params     : aliased Rose.Invocation.Invocation_Record;
      Caps       : Rose.Capabilities.Capability_Array (1 .. Subprogram_Count);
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
      Rose.System_Calls.Bind
        (Item.Interface_Cap,
         Bind_Ids (1 .. 4),
         Caps (1 .. 4),
         Bind_Error);
      if Bind_Error = Rose.Invocation.OK then
         Rose.System_Calls.Bind
           (Item.Interface_Cap,
            Bind_Ids (5 .. 7),
            Caps (5 .. 7),
            Bind_Error);
      end if;
      if Bind_Error /= Rose.Invocation.OK
        and then Bind_Error /= Rose.Invocation.Invalid_Operation
      then
         raise Rose.Interfaces.Objects.Invocation_Error with "Directory.Open";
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
                    with "Directory.Open";
               end if;
               if Params.Control.Flags (Rose.Invocation.Error) then
                  raise Rose.Interfaces.Objects.Invocation_Error
                    with Rose.System_Calls.Reasons.Failure_Message
                      ("Directory.Open",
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
      Item.Directory_Entry_Count := Caps (Directory_Entry_Count_Index + 1);
      Item.Directory_Entry_Name := Caps (Directory_Entry_Name_Index + 1);
      Item.Directory_Entry_Kind := Caps (Directory_Entry_Kind_Index + 1);
      Item.Directory_Entry_Size := Caps (Directory_Entry_Size_Index + 1);
      Item.Find_Entry := Caps (Find_Entry_Index + 1);
      Item.Get_Ordinary_File := Caps (Get_Ordinary_File_Index + 1);
      Item.Get_Directory := Caps (Get_Directory_Index + 1);
      Item.Is_Open := True;
   end Load;

   ----------
   -- Open --
   ----------

   procedure Open
     (Client        : out Directory_Client;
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
