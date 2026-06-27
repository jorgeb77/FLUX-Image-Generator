object FPrincipal: TFPrincipal
  Left = 0
  Top = 0
  Caption = 'FLUX Image Generator'
  ClientHeight = 720
  ClientWidth = 1200
  Color = clBtnFace
  Font.Charset = DEFAULT_CHARSET
  Font.Color = clWindowText
  Font.Height = -12
  Font.Name = 'Segoe UI'
  Font.Style = []
  Position = poScreenCenter
  OnCreate = FormCreate
  OnDestroy = FormDestroy
  TextHeight = 15
  object StatusBar1: TdxStatusBar
    Left = 0
    Top = 697
    Width = 1200
    Height = 23
    Panels = <
      item
        Text = 'Iniciando...'
        Width = 900
      end
      item
        Width = 299
      end>
  end
  object PanelIzq: TdxPanel
    Left = 0
    Top = 0
    Width = 390
    Height = 697
    Align = alLeft
    Color = clBtnFace
    TabOrder = 0
    object LbSepConfig: TdxBevel
      Left = 12
      Top = 514
      Width = 366
      Height = 2
    end
    object LbTitulo: TcxLabel
      Left = 12
      Top = 14
      Caption = 'FLUX Image Generator'
      TabOrder = 11
      Transparent = True
    end
    object LbPrompt: TcxLabel
      Left = 12
      Top = 41
      Caption = 'Prompt:'
      TabOrder = 12
      Transparent = True
    end
    object MemoPrompt: TcxMemo
      Left = 12
      Top = 59
      Properties.ScrollBars = ssVertical
      Style.LookAndFeel.ScrollbarMode = sbmClassic
      Style.LookAndFeel.ScrollMode = scmClassic
      StyleDisabled.LookAndFeel.ScrollbarMode = sbmClassic
      StyleDisabled.LookAndFeel.ScrollMode = scmClassic
      StyleFocused.LookAndFeel.ScrollbarMode = sbmClassic
      StyleFocused.LookAndFeel.ScrollMode = scmClassic
      StyleHot.LookAndFeel.ScrollbarMode = sbmClassic
      StyleHot.LookAndFeel.ScrollMode = scmClassic
      StyleReadOnly.LookAndFeel.ScrollbarMode = sbmClassic
      StyleReadOnly.LookAndFeel.ScrollMode = scmClassic
      TabOrder = 0
      Height = 130
      Width = 366
    end
    object LbAspecto: TcxLabel
      Left = 12
      Top = 213
      Caption = 'Relaci'#243'n de aspecto:'
      TabOrder = 13
      Transparent = True
    end
    object CbAspecto: TcxComboBox
      Left = 12
      Top = 231
      Properties.DropDownListStyle = lsFixedList
      Properties.Items.Strings = (
        '1:1  (1024 x 1024)'
        '16:9 (1360 x 768)'
        '9:16 (768 x 1360)'
        '4:3  (1024 x 768)'
        '3:4  (768 x 1024)'
        '3:2  (1152 x 768)'
        '2:3  (768 x 1152)')
      Style.LookAndFeel.ScrollbarMode = sbmClassic
      Style.LookAndFeel.ScrollMode = scmClassic
      StyleDisabled.LookAndFeel.ScrollbarMode = sbmClassic
      StyleDisabled.LookAndFeel.ScrollMode = scmClassic
      StyleFocused.LookAndFeel.ScrollbarMode = sbmClassic
      StyleFocused.LookAndFeel.ScrollMode = scmClassic
      StyleHot.LookAndFeel.ScrollbarMode = sbmClassic
      StyleHot.LookAndFeel.ScrollMode = scmClassic
      StyleReadOnly.LookAndFeel.ScrollbarMode = sbmClassic
      StyleReadOnly.LookAndFeel.ScrollMode = scmClassic
      TabOrder = 1
      Width = 366
    end
    object LbPasos: TcxLabel
      Left = 12
      Top = 267
      Caption = 'Pasos de muestreo:'
      TabOrder = 14
      Transparent = True
    end
    object LbPasosValor: TcxLabel
      Left = 352
      Top = 267
      Caption = '25'
      TabOrder = 15
      Transparent = True
    end
    object TbPasos: TcxTrackBar
      Left = 12
      Top = 285
      Position = 1
      Properties.Frequency = 10
      Properties.Max = 100
      Properties.Min = 1
      Properties.OnChange = TbPasosPropertiesChange
      TabOrder = 2
      Height = 25
      Width = 366
    end
    object LbGuia: TcxLabel
      Left = 12
      Top = 325
      Caption = 'Escala de gu'#237'a:'
      TabOrder = 16
      Transparent = True
    end
    object EdGuia: TcxSpinEdit
      Left = 12
      Top = 343
      Properties.AssignedValues.MinValue = True
      Properties.Increment = 0.500000000000000000
      Properties.MaxValue = 20.000000000000000000
      Properties.ValueType = vtFloat
      TabOrder = 3
      Width = 178
    end
    object LbSemilla: TcxLabel
      Left = 200
      Top = 325
      Caption = 'Semilla (-1 = aleatoria):'
      TabOrder = 17
      Transparent = True
    end
    object EdSemilla: TcxSpinEdit
      Left = 200
      Top = 343
      Properties.MinValue = -1.000000000000000000
      TabOrder = 4
      Width = 178
    end
    object BtnGenerar: TcxButton
      Left = 12
      Top = 382
      Width = 366
      Height = 35
      Caption = 'Generar imagen'
      Enabled = False
      TabOrder = 5
      OnClick = BtnGenerarClick
    end
    object BtnCancelar: TcxButton
      Left = 12
      Top = 424
      Width = 366
      Height = 28
      Caption = 'Cancelar'
      Enabled = False
      TabOrder = 6
      OnClick = BtnCancelarClick
    end
    object PbProgreso: TcxProgressBar
      Left = 12
      Top = 462
      Properties.AssignedValues.Min = True
      Properties.Max = 100.000000000000000000
      TabOrder = 7
      Width = 366
    end
    object LbProgreso: TcxLabel
      Left = 12
      Top = 483
      Caption = 'Aguardando servidor...'
      TabOrder = 18
      Transparent = True
    end
    object LbHFToken: TcxLabel
      Left = 12
      Top = 522
      Caption = 'Token HuggingFace (FLUX.1-dev lo requiere):'
      TabOrder = 19
      Transparent = True
    end
    object EdHFToken: TcxTextEdit
      Left = 12
      Top = 540
      Properties.EchoMode = eemPassword
      Properties.MaxLength = 200
      TabOrder = 8
      Width = 366
    end
    object LbModelosPath: TcxLabel
      Left = 12
      Top = 571
      Caption = 'Carpeta donde se descarga el modelo (~24 GB):'
      TabOrder = 20
      Transparent = True
    end
    object BtnGuardarCfg: TcxButton
      Left = 12
      Top = 619
      Width = 178
      Height = 27
      Caption = 'Guardar configuraci'#243'n'
      TabOrder = 9
      OnClick = BtnGuardarCfgClick
    end
    object BtnAbrirCarpeta: TcxButton
      Left = 200
      Top = 619
      Width = 178
      Height = 27
      Caption = 'Abrir carpeta de salida'
      TabOrder = 10
      OnClick = BtnAbrirCarpetaClick
    end
    object EdModelosPath: TcxButtonEdit
      Left = 12
      Top = 589
      Properties.Buttons = <
        item
          Default = True
          Kind = bkEllipsis
        end>
      Properties.OnButtonClick = EdModelosPathPropertiesButtonClick
      TabOrder = 21
      Width = 366
    end
    object BtnLimpiarPrompt: TcxButton
      Left = 272
      Top = 193
      Width = 106
      Height = 26
      Caption = 'Limpiar prompt'
      TabOrder = 22
      OnClick = BtnLimpiarPromptClick
    end
  end
  object Splitter1: TcxSplitter
    Left = 390
    Top = 0
    Width = 8
    Height = 697
  end
  object PanelDer: TdxPanel
    Left = 398
    Top = 0
    Width = 802
    Height = 697
    Align = alClient
    TabOrder = 1
    object PanelAcciones: TdxPanel
      Left = 0
      Top = 652
      Width = 800
      Height = 43
      Align = alBottom
      Color = clBtnFace
      TabOrder = 0
      ExplicitTop = 653
      ExplicitWidth = 801
      object BtnGuardar: TcxButton
        Left = 12
        Top = 8
        Width = 140
        Height = 27
        Caption = 'Guardar imagen'
        Enabled = False
        TabOrder = 0
        OnClick = BtnGuardarClick
      end
      object BtnCopiar: TcxButton
        Left = 162
        Top = 8
        Width = 160
        Height = 27
        Caption = 'Copiar al portapapeles'
        Enabled = False
        TabOrder = 1
        OnClick = BtnCopiarClick
      end
      object LbSemillaUsada: TcxLabel
        Left = 340
        Top = 10
        Caption = 'Semilla: ---'
        TabOrder = 2
        Transparent = True
      end
      object LbDimensiones: TcxLabel
        Left = 480
        Top = 10
        TabOrder = 3
        Transparent = True
      end
    end
    object ImgResultado: TcxImage
      Left = 0
      Top = 0
      Align = alClient
      TabOrder = 1
      ExplicitWidth = 801
      ExplicitHeight = 653
      Height = 652
      Width = 800
    end
  end
  object Timer1: TTimer
    Enabled = False
    Interval = 300
    OnTimer = Timer1Timer
    Left = 330
    Top = 24
  end
  object SaveDialog1: TdxSaveFileDialog
    DefaultExt = 'png'
    Filter = 
      'PNG Images (*.png)|*.png|JPEG Images (*.jpg)|*.jpg|All Files (*.' +
      '*)|*.*'
    Title = 'Guardar imagen generada'
    Left = 462
    Top = 36
  end
  object FileOpenDialog1: TFileOpenDialog
    FavoriteLinks = <>
    FileTypes = <>
    Options = [fdoPickFolders]
    Title = 'Seleccione la carpeta'
    Left = 1029
    Top = 252
  end
end
