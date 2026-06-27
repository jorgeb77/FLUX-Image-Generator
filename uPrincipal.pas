unit uPrincipal;

interface

uses
  Winapi.Windows, Winapi.ShellAPI, System.SysUtils, System.Classes,
  System.IOUtils, System.Threading, System.IniFiles, Vcl.Graphics, Vcl.Controls,
  Vcl.Forms, Vcl.ExtCtrls, Vcl.Clipbrd, Vcl.Imaging.pngimage, Vcl.Menus,
  Vcl.Dialogs, Vcl.StdCtrls,
  System.JSON, System.Net.HttpClient, System.Net.URLClient, System.NetConsts,
  cxGraphics, cxControls, cxLookAndFeels, cxLookAndFeelPainters, cxLabel,
  cxMemo, cxDropDownEdit, cxTrackBar, cxSpinEdit, cxButtons, cxProgressBar,
  cxTextEdit, cxImage, cxSplitter, dxPanel, dxBevel, dxStatusBar,
  cxGeometry, dxFramedControl, cxContainer, cxEdit, dxShellDialogs,
  cxMaskEdit, dxCoreGraphics, cxButtonEdit, uServerManager;

type
  TRelacionAspecto = record
    Nombre : string;
    Ancho  : Integer;
    Alto   : Integer;
  end;

  TFPrincipal = class(TForm)
    // --- Layout principal ---
    PanelIzq       : TdxPanel;
    Splitter1      : TcxSplitter;
    PanelDer       : TdxPanel;

    // --- Panel izquierdo: controles ---
    LbTitulo       : TcxLabel;
    LbPrompt       : TcxLabel;
    MemoPrompt     : TcxMemo;
    LbAspecto      : TcxLabel;
    CbAspecto      : TcxComboBox;
    LbPasos        : TcxLabel;
    LbPasosValor   : TcxLabel;
    TbPasos        : TcxTrackBar;
    LbGuia         : TcxLabel;
    EdGuia         : TcxSpinEdit;
    LbSemilla      : TcxLabel;
    EdSemilla      : TcxSpinEdit;
    BtnGenerar     : TcxButton;
    BtnCancelar    : TcxButton;
    PbProgreso     : TcxProgressBar;
    LbProgreso     : TcxLabel;
    LbSepConfig    : TdxBevel;
    LbHFToken      : TcxLabel;
    EdHFToken      : TcxTextEdit;
    LbModelosPath  : TcxLabel;
    BtnGuardarCfg  : TcxButton;
    BtnAbrirCarpeta: TcxButton;

    // --- Panel derecho: imagen ---
    ImgResultado   : TcxImage;
    PanelAcciones  : TdxPanel;
    BtnGuardar     : TcxButton;
    BtnCopiar      : TcxButton;
    LbSemillaUsada : TcxLabel;
    LbDimensiones  : TcxLabel;

    // --- Generales ---
    StatusBar1     : TdxStatusBar;
    Timer1         : TTimer;
    SaveDialog1    : TdxSaveFileDialog;
    EdModelosPath: TcxButtonEdit;
    FileOpenDialog1: TFileOpenDialog;
    BtnLimpiarPrompt: TcxButton;

    procedure FormCreate(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure BtnGenerarClick(Sender: TObject);
    procedure BtnCancelarClick(Sender: TObject);
    procedure BtnGuardarClick(Sender: TObject);
    procedure BtnCopiarClick(Sender: TObject);
    procedure BtnGuardarCfgClick(Sender: TObject);
    procedure BtnAbrirCarpetaClick(Sender: TObject);
    procedure Timer1Timer(Sender: TObject);
    procedure EdModelosPathPropertiesButtonClick(Sender: TObject;
      AButtonIndex: Integer);
    procedure TbPasosPropertiesChange(Sender: TObject);
    procedure BtnLimpiarPromptClick(Sender: TObject);

  private
    FServerManager   : TServerManager;
    FGenerando       : Boolean;
    FCancelado       : Boolean;
    FTareaActual     : ITask;
    FUltimaImagen    : string;
    FDirSalida       : string;
    FModelosPath     : string;
    FConfigPath      : string;
    FAnimDir         : Integer;

    procedure OnStatusServidor(Sender : TObject; Status : TServerStatus;
      const Mensaje : string; Progreso : Integer);
    procedure IniciarServidor;
    procedure GenerarImagen;
    procedure ActualizarUI;
    procedure CarregarConfig;
    procedure SalvarConfig;
    procedure MostrarImagen(const Ruta : string);
    procedure ActualizarStatusBar(const Texto : string; Panel : Integer = 0);
    function ObtenerAspecto(out Ancho, Alto : Integer) : Boolean;
    function ConstruirJSON : string;
    function DireccionSalida : string;
    function ResolverBackendDir : string;
  public
    // -
  end;

var
  FPrincipal: TFPrincipal;

const
  RELACIONES_ASPECTO : array[0..6] of TRelacionAspecto = (
    (Nombre: '1:1  (1024 x 1024)'; Ancho: 1024; Alto: 1024),
    (Nombre: '16:9 (1360 x 768)';  Ancho: 1360; Alto: 768),
    (Nombre: '9:16 (768 x 1360)';  Ancho: 768;  Alto: 1360),
    (Nombre: '4:3  (1024 x 768)';  Ancho: 1024; Alto: 768),
    (Nombre: '3:4  (768 x 1024)';  Ancho: 768;  Alto: 1024),
    (Nombre: '3:2  (1152 x 768)';  Ancho: 1152; Alto: 768),
    (Nombre: '2:3  (768 x 1152)';  Ancho: 768;  Alto: 1152)
  );

implementation

{$R *.dfm}

{ TFPrincipal }

procedure TFPrincipal.FormCreate(Sender: TObject);
var
  ExeDir, BackendDir : string;
begin
  FGenerando    := False;
  FCancelado    := False;
  FAnimDir      := 1;
  FUltimaImagen := '';

  ExeDir := TPath.GetDirectoryName(Application.ExeName);

  // Config en mismo directorio del exe
  FConfigPath := TPath.Combine(ExeDir, 'config.ini');
  CarregarConfig;

  // Directorio de salida de imagenes
  FDirSalida := DireccionSalida;

  if not TDirectory.Exists(FDirSalida) then
    TDirectory.CreateDirectory(FDirSalida);

  // Crear carpeta de modelos si no existe
  if not TDirectory.Exists(FModelosPath) then
    TDirectory.CreateDirectory(FModelosPath);

  // Valores iniciales de los controles
  TbPasos.Position     := 25;
  LbPasosValor.Caption := '25';
  EdGuia.Value         := 3.5;
  EdSemilla.Value      := -1;
  CbAspecto.ItemIndex  := 0;

  // Crear y configurar el gestor del servidor
  FServerManager := TServerManager.Create;
  FServerManager.Puerto       := 8787;
  FServerManager.OnStatus     := OnStatusServidor;
  FServerManager.HFToken      := EdHFToken.Text;
  FServerManager.ModelosPath  := FModelosPath;
  BackendDir                  := ResolverBackendDir;
  FServerManager.VenvPath     := TPath.Combine(BackendDir, '.venv');
  FServerManager.ScriptPath   := TPath.Combine(BackendDir, 'server.py');

  ActualizarUI;
  IniciarServidor;
end;

procedure TFPrincipal.FormDestroy(Sender: TObject);
begin
  Timer1.Enabled := False;
  if Assigned(FServerManager) then
    begin
      FServerManager.Stop;
      FServerManager.Free;
    end;
end;

// ---------------------------------------------------------------------------
// Servidor
// ---------------------------------------------------------------------------

procedure TFPrincipal.IniciarServidor;
begin
  ActualizarStatusBar('Iniciando servidor FLUX...');
  PbProgreso.Position := 0;
  LbProgreso.Caption := 'Iniciando servidor Python...';
  FServerManager.Start;
end;

procedure TFPrincipal.OnStatusServidor(Sender : TObject; Status : TServerStatus;
  const Mensaje : string; Progreso : Integer);
begin
  LbProgreso.Caption := Mensaje;

  case Status of
    ssOffline:
      begin
        ActualizarStatusBar('Servidor offline');
        PbProgreso.Position := 0;
        BtnGenerar.Enabled  := False;
      end;

    ssIniciando, ssCargando:
      begin
        ActualizarStatusBar('Cargando modelo FLUX... ' + IntToStr(Progreso) + '%');
        PbProgreso.Position := Progreso;
        BtnGenerar.Enabled  := False;
      end;

    ssListo:
      begin
        ActualizarStatusBar(Mensaje + '  |  Salida: ' + FDirSalida);
        PbProgreso.Position := 100;
        BtnGenerar.Enabled  := True;
        LbProgreso.Caption  := Mensaje;
      end;

    ssError:
      begin
        ActualizarStatusBar('Error: ' + Mensaje);
        PbProgreso.Position := 0;
        BtnGenerar.Enabled := False;
        LbProgreso.Caption := 'Error: ' + Mensaje;
        MessageBox(Handle, PChar('No se pudo iniciar el servidor Python.'#13#10#13#10 +
                   Mensaje + #13#10#13#10 +
                   'Verifica que el entorno virtual existe y las dependencias estan instaladas.'#13#10 +
                   'Ejecuta backend\setup_venv.bat si es la primera vez.'),
                   'Error de servidor', MB_OK or MB_ICONERROR);
      end;
  end;
end;

// ---------------------------------------------------------------------------
// Generacion de imagen
// ---------------------------------------------------------------------------

procedure TFPrincipal.GenerarImagen;
var
  ServerURL, BodyJSON : string;
  Tarea : ITask;
begin
  if FGenerando then
    Exit;

  if not FServerManager.EstaListo then
    begin
      MessageBox(Handle,
        'El servidor aun no esta listo. Espera a que el modelo termine de cargar.',
        'Servidor no disponible', MB_OK or MB_ICONWARNING);
      Exit;
    end;

  if Trim(MemoPrompt.Text) = '' then
    begin
      MessageBox(Handle,'Escribe un prompt para describir la imagen que deseas generar.',
        'Prompt requerido', MB_OK or MB_ICONINFORMATION);
      MemoPrompt.SetFocus;
      Exit;
    end;

  FGenerando    := True;
  FCancelado    := False;
  FUltimaImagen := '';

  ActualizarUI;
  ActualizarStatusBar('Generando imagen... esto puede tardar 1-3 minutos');
  LbProgreso.Caption := 'Enviando solicitud al modelo...';

  // Animacion del progress bar via Timer1
  PbProgreso.Position := 0;
  Timer1.Interval     := 1000; // Consultar cada segundo
  Timer1.Enabled      := True;

  ServerURL := FServerManager.BaseURL;
  BodyJSON  := ConstruirJSON;

  Tarea := TTask.Create(procedure
  var
    Client    : THTTPClient;
    Content   : TStringStream;
    Response  : IHTTPResponse;
    RespJSON  : TJSONObject;
    RutaImg   : string;
    SemillaUs : Int64;
    AnchoUs   : Integer;
    AltoUs    : Integer;
    MsgError  : string;
  begin
    MsgError := '';
    RutaImg  := '';

    Client  := THTTPClient.Create;
    Content := TStringStream.Create(BodyJSON, TEncoding.UTF8);
    try
      Client.ConnectionTimeout := 10000;
      Client.ResponseTimeout   := 300000; // 5 minutos es suficiente para FLUX
      try
        Client.ContentType := 'application/json';
        Response := Client.Post(ServerURL + '/generar', Content);

        if Response.StatusCode = 200 then
          begin
            RespJSON := TJSONObject.ParseJSONValue(Response.ContentAsString) as TJSONObject;
            if Assigned(RespJSON) then
              try
                RutaImg   := RespJSON.GetValue<string>('ruta_imagen', '');
                SemillaUs := RespJSON.GetValue<Int64>('semilla_usada', 0);
                AnchoUs   := RespJSON.GetValue<Integer>('ancho', 0);
                AltoUs    := RespJSON.GetValue<Integer>('alto', 0);
              finally
                RespJSON.Free;
              end;
          end
        else if Response.StatusCode = 499 then
          begin
            // Cancelado por el usuario en el servidor
            FCancelado := True;
          end
        else
          begin
            RespJSON := TJSONObject.ParseJSONValue(Response.ContentAsString) as TJSONObject;
            if Assigned(RespJSON) then
              try
                MsgError := RespJSON.GetValue<string>('detail', 'Error desconocido');
              finally
                RespJSON.Free;
              end
            else
              MsgError := 'Error HTTP ' + IntToStr(Response.StatusCode);
          end;
      except
        on E: Exception do
          if not FCancelado then
            MsgError := 'Error de conexion: ' + E.Message;
      end;
    finally
      Content.Free;
      Client.Free;
    end;

    // Actualizar UI en hilo principal
    TThread.Synchronize(nil, procedure
    begin
      Timer1.Enabled := False;
      FGenerando := False;

      if FCancelado then
        begin
          LbProgreso.Caption := 'Generación cancelada.';
          ActualizarStatusBar('Cancelado por el usuario');
          PbProgreso.Position := 0;
        end
      else if MsgError <> '' then
        begin
          LbProgreso.Caption := 'Error: ' + MsgError;
          ActualizarStatusBar('Error al generar');
          PbProgreso.Position := 0;
          MessageBox(Handle,
                     PChar('Error al generar la imagen:'#13#10#13#10 + MsgError),
                     'Error de generación', MB_OK or MB_ICONERROR);
        end
      else if RutaImg <> '' then
        begin
          FUltimaImagen := RutaImg;
          MostrarImagen(RutaImg);
          LbProgreso.Caption := 'Imagen generada exitosamente.';
          LbSemillaUsada.Caption := 'Semilla: ' + IntToStr(SemillaUs);
          LbDimensiones.Caption  := IntToStr(AnchoUs) + ' x ' + IntToStr(AltoUs) + ' px';
          ActualizarStatusBar('Imagen generada  |  Salida: ' + FDirSalida);
          PbProgreso.Position := 100;
        end;

      ActualizarUI;
    end);
  end);

  FTareaActual := Tarea;
  Tarea.Start;
end;

// ---------------------------------------------------------------------------
// Auxiliares
// ---------------------------------------------------------------------------

function TFPrincipal.ConstruirJSON : string;
var
  JSON : TJSONObject;
  Ancho, Alto, Pasos : Integer;
  Semilla : Int64;
  Guia : Double;
begin
  ObtenerAspecto(Ancho, Alto);
  Pasos   := TbPasos.Position;
  Guia    := Double(EdGuia.Value);
  Semilla := Int64(EdSemilla.Value);

  JSON := TJSONObject.Create;
  try
    JSON.AddPair('prompt',            MemoPrompt.Text);
    JSON.AddPair('ancho',             TJSONNumber.Create(Ancho));
    JSON.AddPair('alto',              TJSONNumber.Create(Alto));
    JSON.AddPair('pasos',             TJSONNumber.Create(Pasos));
    JSON.AddPair('guia',              TJSONNumber.Create(Guia));
    JSON.AddPair('semilla',           TJSONNumber.Create(Semilla));
    JSON.AddPair('directorio_salida', FDirSalida);
    Result := JSON.ToString;
  finally
    JSON.Free;
  end;
end;

function TFPrincipal.ObtenerAspecto(out Ancho, Alto : Integer) : Boolean;
var
  Idx : Integer;
begin
  Idx := CbAspecto.ItemIndex;
  if (Idx >= 0) and (Idx <= High(RELACIONES_ASPECTO)) then
    begin
      Ancho  := RELACIONES_ASPECTO[Idx].Ancho;
      Alto   := RELACIONES_ASPECTO[Idx].Alto;
      Result := True;
    end
  else
    begin
      Ancho  := 1024;
      Alto   := 1024;
      Result := False;
    end;
end;

function TFPrincipal.DireccionSalida : string;
begin
  Result := TPath.Combine(TPath.GetAppPath, 'FLUX Images');
end;

procedure TFPrincipal.EdModelosPathPropertiesButtonClick(Sender: TObject;
  AButtonIndex: Integer);
begin
  if FileOpenDialog1.Execute then
    EdModelosPath.Text := FileOpenDialog1.FileName;
end;

function TFPrincipal.ResolverBackendDir : string;
const
  SUBCARPETAS: array[0..4] of string = (
    'backend',          // EXE en raiz del proyecto
    '..\backend',       // EXE un nivel abajo (ej: Debug\)
    '..\..\backend',    // EXE dos niveles abajo (ej: Win32\Debug\)
    '..\..\..\backend', // EXE tres niveles abajo (ej: plataforma\Win32\Debug\)
    '..\..\..\..\backend'
  );
var
  ExeDir    : string;
  Candidato : string;
  I         : Integer;
begin
  ExeDir := TPath.GetDirectoryName(Application.ExeName);

  for I := 0 to High(SUBCARPETAS) do
    begin
      Candidato := TPath.GetFullPath(TPath.Combine(ExeDir, SUBCARPETAS[I]));
      if TDirectory.Exists(Candidato) then
        begin
          Result := Candidato;
          Exit;
        end;
    end;

  // Fallback: mismo directorio del exe + backend (se creara si no existe)
  Result := TPath.Combine(ExeDir, 'backend');
end;

procedure TFPrincipal.MostrarImagen(const Ruta : string);
begin
  if not TFile.Exists(Ruta) then
    Exit;
  try
    ImgResultado.Picture.LoadFromFile(Ruta);
    BtnGuardar.Enabled := True;
    BtnCopiar.Enabled  := True;
  except
    on E: Exception do
      MessageBox(Handle, PChar('No se pudo cargar la imagen:'#13#10 + E.Message),
                 'Error', MB_OK or MB_ICONERROR);
  end;
end;

procedure TFPrincipal.ActualizarUI;
begin
  BtnGenerar.Enabled   := FServerManager.EstaListo and not FGenerando;
  BtnCancelar.Enabled  := FGenerando;
  MemoPrompt.Enabled       := not FGenerando;
  BtnLimpiarPrompt.Enabled := not FGenerando;
  CbAspecto.Enabled        := not FGenerando;
  TbPasos.Enabled          := not FGenerando;
  EdGuia.Enabled           := not FGenerando;
  EdSemilla.Enabled        := not FGenerando;
end;

procedure TFPrincipal.ActualizarStatusBar(const Texto : string; Panel : Integer);
begin
  StatusBar1.Panels[Panel].Text := Texto;
end;

// ---------------------------------------------------------------------------
// Configuracion
// ---------------------------------------------------------------------------

procedure TFPrincipal.CarregarConfig;
var
  INI              : TIniFile;
  DefaultModelos   : string;
begin
  DefaultModelos := TPath.Combine(TPath.GetHomePath, 'Modelos');

  if not TFile.Exists(FConfigPath) then
    begin
      FModelosPath        := DefaultModelos;
      EdModelosPath.Text  := DefaultModelos;
      Exit;
    end;

  INI := TIniFile.Create(FConfigPath);
  try
    EdHFToken.Text     := INI.ReadString('HuggingFace', 'Token', '');
    FDirSalida         := INI.ReadString('Salida',      'Directorio', DireccionSalida);
    FModelosPath       := INI.ReadString('Modelos',     'Directorio', DefaultModelos);
    EdModelosPath.Text := FModelosPath;
  finally
    INI.Free;
  end;
end;

procedure TFPrincipal.SalvarConfig;
var
  INI : TIniFile;
begin
  FModelosPath := Trim(EdModelosPath.Text);
  if FModelosPath = '' then
    FModelosPath := TPath.Combine(TPath.GetHomePath, 'Modelos');

  INI := TIniFile.Create(FConfigPath);
  try
    INI.WriteString('HuggingFace', 'Token',      EdHFToken.Text);
    INI.WriteString('Salida',      'Directorio', FDirSalida);
    INI.WriteString('Modelos',     'Directorio', FModelosPath);
  finally
    INI.Free;
  end;
end;

// ---------------------------------------------------------------------------
// Eventos de controles
// ---------------------------------------------------------------------------

procedure TFPrincipal.TbPasosPropertiesChange(Sender: TObject);
begin
  LbPasosValor.Caption := IntToStr(TbPasos.Position);
end;

procedure TFPrincipal.BtnGenerarClick(Sender: TObject);
begin
  GenerarImagen;
end;

procedure TFPrincipal.BtnCancelarClick(Sender: TObject);
var
  ServerURL : string;
begin
  FCancelado          := True;
  BtnCancelar.Enabled := False;

  // Detener animacion inmediatamente
  Timer1.Enabled      := False;
  PbProgreso.Position := 0;
  LbProgreso.Caption  := 'Cancelando... espera que el modelo termine el paso actual.';

  // Notificar al servidor para que detenga la generacion en el proximo paso
  ServerURL := FServerManager.BaseURL;
  TTask.Run(procedure
  var
    Client  : THTTPClient;
    Content : TStringStream;
  begin
    Client  := THTTPClient.Create;
    Content := TStringStream.Create('', TEncoding.UTF8);
    try
      Client.ConnectionTimeout := 3000;
      Client.ResponseTimeout   := 5000;
      try
        Client.Post(ServerURL + '/cancelar', Content);
      except
        // Si el servidor no responde, FCancelado ya descartara el resultado igualmente
      end;
    finally
      Content.Free;
      Client.Free;
    end;
  end);
end;

procedure TFPrincipal.BtnGuardarClick(Sender: TObject);
var
  Ancho, Alto : Integer;
begin
  if FUltimaImagen = '' then
    Exit;

  ObtenerAspecto(Ancho, Alto);
  SaveDialog1.FileName    := Format('flux_%dx%d', [Ancho, Alto]);
  SaveDialog1.InitialDir  := FDirSalida;

  if SaveDialog1.Execute then
    begin
      TFile.Copy(FUltimaImagen, SaveDialog1.FileName, True);
      MessageBox(Handle, PChar('Imagen guardada en:'#13#10 + SaveDialog1.FileName),
                 'Guardado', MB_OK or MB_ICONINFORMATION);
    end;
end;

procedure TFPrincipal.BtnLimpiarPromptClick(Sender: TObject);
begin
  MemoPrompt.Lines.Clear;
  MemoPrompt.SetFocus;
end;

procedure TFPrincipal.BtnCopiarClick(Sender: TObject);
begin
  if not Assigned(ImgResultado.Picture.Graphic) then
    Exit;

  Clipboard.Assign(ImgResultado.Picture.Bitmap);
  LbProgreso.Caption := 'Imagen copiada al portapapeles.';
end;

procedure TFPrincipal.BtnGuardarCfgClick(Sender: TObject);
begin
  FServerManager.HFToken     := EdHFToken.Text;
  FServerManager.ModelosPath := Trim(EdModelosPath.Text);
  SalvarConfig;

  // Crear carpeta si no existe
  if FModelosPath <> '' then
    if not TDirectory.Exists(FModelosPath) then
      TDirectory.CreateDirectory(FModelosPath);

  MessageBox(Handle,'Configuración guardada. Reinicia la app para aplicar los cambios.',
             'Configuración', MB_OK or MB_ICONINFORMATION);
end;

procedure TFPrincipal.BtnAbrirCarpetaClick(Sender: TObject);
begin
  if not TDirectory.Exists(FDirSalida) then
    TDirectory.CreateDirectory(FDirSalida);
  ShellExecute(0, 'open', PChar(FDirSalida), nil, nil, SW_SHOWNORMAL);
end;

procedure TFPrincipal.Timer1Timer(Sender: TObject);
var
  Health : TServerHealth;
  Pct    : Double;
begin
  if not FGenerando then
    begin
      Timer1.Enabled := False;
      Exit;
    end;

  if FCancelado then
    begin
      LbProgreso.Caption := 'Cancelando generación...';
      PbProgreso.Position := 0;
      Exit;
    end;

  // Polling de estado real al servidor
  if FServerManager.ObtenerHealth(Health) then
    begin
      if Health.Generando then
        begin
          if Health.PasosTotales > 0 then
            begin
              Pct := (Health.PasoActual / Health.PasosTotales) * 100;
              PbProgreso.Position := Round(Pct);
              LbProgreso.Caption := Format('Generando: Paso %d de %d', 
                                          [Health.PasoActual, Health.PasosTotales]);
              ActualizarStatusBar(Format('Generando imagen: %d%%', [Round(Pct)]));
            end;
        end;
    end;
end;

end.
