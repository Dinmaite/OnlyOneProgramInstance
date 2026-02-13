unit OnlyOneProgramInstance;

interface

uses Windows, Forms, SysUtils, Mailslot;

implementation

var
  AppHandle: THandle;
  MutexHandle: THandle;
  MailSlotServer: TMailslotServer;

function GetFileProductData(const FileName: string): string;
(*
  Имя 	                  Описание
  Комментарии 	          Дополнительные сведения, которые должны отображаться в целях диагностики.
  Companyname 	          Компания, создающая файл, например Microsoft Corporation или Standard Microsystems Corporation, Inc. Эта строка является обязательной.
  FileDescription 	      Описание файла, представляемого пользователям. Эта строка может отображаться в списке, когда пользователь выбирает файлы для установки, например "Драйвер клавиатуры для AT-Style Клавиатуры". Эта строка является обязательной.
  FileVersion 	          Номер версии файла, например "3.10" или "5.00.RC2". Эта строка является обязательной.
  InternalName 	          Внутреннее имя файла, если оно существует, например имя модуля, если файл является библиотекой динамической компоновки. Если у файла нет внутреннего имени, эта строка должна быть исходной без расширения. Эта строка является обязательной.
  LegalCopyright 	        Уведомления об авторских правах, применимые к файлу. Он должен включать полный текст всех уведомлений, юридические символы, даты авторских прав и т. д. Эта строка является необязательной.
  LegalTrademarks 	      Товарные знаки и зарегистрированные товарные знаки, применяемые к файлу. Это должен быть полный текст всех уведомлений, допустимых символов, номера товарных знаков и так далее. Эта строка является необязательной.
  OriginalFilename 	      Исходное имя файла, не включая путь. Эти сведения позволяют приложению определить, переименован ли файл пользователем. Формат имени зависит от файловой системы, для которой был создан файл. Эта строка является обязательной.
  PrivateBuild 	          Сведения о закрытой версии файла, например " Создано TESTER1 в \TESTBED". Эта строка должна присутствовать только в том случае , если VS_FF_PRIVATEBUILD указан в параметре fileflags корневого блока.
  ProductName 	          Имя продукта, с которым распространяется файл. Эта строка является обязательной.
  ProductVersion 	        Версия продукта, с которым распространяется файл, например "3.10" или "5.00.RC2". Эта строка является обязательной.
  SpecialBuild 	          Текст, указывающий, чем эта версия файла отличается от стандартной версии, например "Частная сборка для TESTER1 для решения проблем с мышью на компьютерах M250 и M250E". Эта строка должна присутствовать только в том случае , если VS_FF_SPECIALBUILD указан в параметре fileflags корневого блока.
*)
type
  TLangAndCodePage = record
    wLanguage: WORD;
    wCodePage: WORD;
  end;

  PLangAndCodePage = ^TLangAndCodePage;
var
  InfoSize: DWORD;
  VerInfo: Pointer;
  Value: PChar;
  ValueSize: DWORD;
  LangAndCodePage: Pointer;
  TranslateBytes: DWORD;
  Ptr: PLangAndCodePage;
  SubBlock: string;
begin
  Result := '';
  InfoSize := GetFileVersionInfoSize(PChar(FileName), InfoSize);
  if InfoSize <> 0 then
  begin
    GetMem(VerInfo, InfoSize);
    try
      if GetFileVersionInfo(PChar(FileName), 0, InfoSize, VerInfo) then
      begin
        // Get the translation information (language and codepage)
        if VerQueryValue(VerInfo, '\\VarFileInfo\\Translation', LangAndCodePage,
          TranslateBytes) then
        begin
          Ptr := LangAndCodePage;
          SubBlock := Format('\\StringFileInfo\\%04.4X%04.4X\\ProductName',
            [Ptr.wLanguage, Ptr.wCodePage]);
          VerQueryValue(VerInfo, PChar(SubBlock), Pointer(Value), ValueSize);
          Result := Value;
          SubBlock := Format('\\StringFileInfo\\%04.4X%04.4X\\LegalCopyright',
            [Ptr.wLanguage, Ptr.wCodePage]);
          Value := '';
          VerQueryValue(VerInfo, PChar(SubBlock), Pointer(Value), ValueSize);
          Result := Result + Value;
        end;
      end;
    finally
      FreeMem(VerInfo, InfoSize);
    end;
  end;
end;

procedure CallBack(Mess: AnsiString);
begin
  if Mess = 'Restore' then
  begin
    Application.Restore;
    // ShowWindow(WindowHandle, SW_RESTORE);  Not needed for now
    SetForegroundWindow(AppHandle);
  end;
end;

procedure Acquire;
var
  MutexName: string;
begin
  AppHandle := Application.Handle;

  MutexName := GetFileProductData(ParamStr(0));

  MutexHandle := OpenMutex(MUTEX_ALL_ACCESS, False, PWideChar(MutexName));
  if MutexHandle <> 0 then
  begin
    with TMailSlotClient.Create(MutexName) do
    begin
      SendMessage('Restore');
      Free;
    end;
    Halt;
  end;

  MutexHandle := CreateMutex(nil, False, PWideChar(MutexName));

  MailSlotServer := TMailslotServer.Create(MutexName);
  MailSlotServer.CallBackProcedure := CallBack;
end;

initialization

Acquire;

finalization

ReleaseMutex(MutexHandle);
CloseHandle(MutexHandle);
if Assigned(MailSlotServer) then
  MailSlotServer.Free;

end.
