# 🧮 Calculadora Digital DX-2000

<div align="center">

![Delphi](https://img.shields.io/badge/Delphi-XE2%2B-EE1F35?style=for-the-badge&logo=delphi&logoColor=white)
![Pascal](https://img.shields.io/badge/Object%20Pascal-VCL-0052CC?style=for-the-badge&logo=embarcadero&logoColor=white)
![Windows](https://img.shields.io/badge/Windows-Desktop-0078D4?style=for-the-badge&logo=windows&logoColor=white)
![Status](https://img.shields.io/badge/Status-Concluído-success?style=for-the-badge)

### *Uma calculadora desktop com design retro-moderno, construída do zero em Delphi/Object Pascal*

</div>

---

## 📸 Visual do Projeto

<div align="center">

![Calculadora Digital DX-2000 — Delphi 12 em execução](assets/screenshot.png)

*Calculadora Digital DX-2000 rodando no Delphi 12 Community Edition — Windows 32-bit*

</div>

> 🎨 **Design Retro-Moderno** — Cinza clássico Windows 2000, botões com gradiente e borda 3D animada, display estilo calculadora de bolso.

### Layout da Interface

```
┌─────────────────────────────────────────┐
│  ◆  CALCULADORA DIGITAL    MODEL: DX-2000│
│  ┌───────────────────────────────────┐   │
│  │ DIGIT  PRO                DX-2000 │   │
│  │ ─────────────────────────────── │   │
│  │                    125 × 5 =     │   │
│  │                            625   │   │
│  └───────────────────────────────────┘   │
│                                          │
│  [ C  ] [ ⌫  ] [ %  ] [ ÷  ]           │
│  [ 7  ] [ 8  ] [ 9  ] [ ×  ]           │
│  [ 4  ] [ 5  ] [ 6  ] [ −  ]           │
│  [ 1  ] [ 2  ] [ 3  ] [ +  ]           │
│  [ ±  ] [ 0  ] [ ,  ] [ =  ]           │
└─────────────────────────────────────────┘
```

---

## 👨‍💻 Desenvolvedor

<div align="center">

| | |
|---|---|
| **Nome** | Leonardo Lemos |
| **E-mail** | leolemosdevs@gmail.com |
| **Tecnologia** | Delphi / Object Pascal (VCL) |
| **Plataforma** | Windows Desktop (Win32/Win64) |

</div>

---

## 📁 Estrutura do Projeto

```
Calculadora/
│
├── 📄 Calculadora.dpr       → Arquivo de projeto (entry point)
├── 📄 UnitMain.pas          → Código-fonte principal (lógica + interface)
├── 📄 UnitMain.dfm          → Definição do formulário base
└── 📄 README.md             → Esta documentação
```

---

## 🏗️ Arquitetura do Código

O projeto é composto por **duas classes principais** implementadas em um único arquivo `UnitMain.pas`:

### 🔷 `TBotaoRetro` — Botão Customizado

> Herda de `TCustomControl` — controle desenhado completamente à mão, sem depender de componentes visuais padrão do Windows.

```pascal
TBotaoRetro = class(TCustomControl)
private
  FEstilo     : TEstiloBotao;   // Tipo: Num, Fn, Op, Igual
  FPressionado: Boolean;        // Estado: clicado?
  FHover      : Boolean;        // Estado: mouse em cima?
  ...
end;
```

**Responsabilidades:**
- Desenhar o próprio gradiente via `Canvas.MoveTo/LineTo`
- Simular borda 3D raised/depressed
- Responder a hover (`CM_MOUSEENTER` / `CM_MOUSELEAVE`)
- Animar o "afundamento" ao clique (`MouseDown/Up`)
- Aplicar cantos arredondados via `SetWindowRgn` (WinAPI)

---

### 🔶 `TFormCalculadora` — Formulário Principal

> Herda de `TForm` (VCL). Todo o layout é criado **programaticamente** — sem editor visual (DFM apenas define o formulário base).

```pascal
TFormCalculadora = class(TForm)
  // Display
  pnlFrame    : TPanel;         // Frame principal com borda elevada
  pnlLCD      : TPanel;        // Área do display
  lblExpressao: TLabel;        // Linha da expressão (ex: 8 + 3 =)
  lblDisplay  : TLabel;        // Número em destaque (ex: 65)
  // Estado
  FDisplay   : string;         // Número exibido
  FOperando  : Double;         // Primeiro operando armazenado
  FOperacao  : string;         // Operador pendente: +, −, ×, ÷
  FNovoNum   : Boolean;        // Aguarda dígito novo?
  FResultado : Boolean;        // Acabou de mostrar resultado?
  ...
end;
```

---

## ⚙️ Como Foi Construído

### 1️⃣ Formulário e Layout (sem DFM visual)

Todo o layout é criado em `FormCreate` → `CriarLayout`. Isso dá controle total sobre posicionamento e cores, sem depender do editor visual:

```pascal
procedure TFormCalculadora.CriarLayout;
begin
  Color := COR_CINZA;          // fundo cinza Windows 2000

  // Frame com borda elevada (bvRaised)
  pnlFrame := TPanel.Create(Self);
  pnlFrame.BevelOuter := bvRaised;
  pnlFrame.BevelWidth := 2;

  // Display LCD (borda bvLowered = efeito de tela encaixada)
  pnlLCD := TPanel.Create(Self);
  pnlLCD.BevelOuter := bvLowered;

  // Cria os 20 botões automaticamente por linha/coluna
  AddBotao('C', 0, 0, ebFn);  AddBotao('⌫', 1, 0, ebFn);
  AddBotao('7', 0, 1, ebNum); { ... }
end;
```

---

### 2️⃣ Botões com Gradiente e Efeito 3D

O botão customizado `TBotaoRetro` é pintado por completo no método `Paint`, sem nenhum componente filho:

```pascal
procedure TBotaoRetro.Paint;
begin
  // Passo 1: Desenha gradiente vertical (topo claro → base escuro)
  DesenharGradiente(Inner, C1, C2);

  // Passo 2: Desenha borda 3D (raised ou depressed conforme estado)
  DesenharBorda3D(R, FPressionado);

  // Passo 3: Centraliza o texto com offset de 1px ao pressionar
  OffsetRect(Inner, Ofs, Ofs);
  DrawText(Canvas.Handle, PChar(Caption), -1, Inner,
    DT_CENTER or DT_VCENTER or DT_SINGLELINE);
end;
```

**O algoritmo do gradiente** interpola linearmente entre duas cores RGB, linha por linha:

```pascal
for I := 0 to H - 1 do
begin
  Canvas.Pen.Color := RGB(
    R1 + (R2 - R1) * I div H,   // vermelho interpolado
    G1 + (G2 - G1) * I div H,   // verde interpolado
    B1 + (B2 - B1) * I div H    // azul interpolado
  );
  Canvas.MoveTo(R.Left, R.Top + I);
  Canvas.LineTo(R.Right, R.Top + I);
end;
```

---

### 3️⃣ Cantos Arredondados (WinAPI)

Usa a função `SetWindowRgn` do Windows API para cortar a janela do botão em formato arredondado:

```pascal
procedure TBotaoRetro.CreateWnd;
var Rgn: HRGN;
begin
  inherited;
  Rgn := CreateRoundRectRgn(0, 0, Width + 1, Height + 1, 10, 10);
  SetWindowRgn(Handle, Rgn, True);   // Define a região visível/clicável
end;
```

> ✅ Com isso, os cliques nos cantos são automaticamente ignorados — o comportamento é 100% correto, sem gambiarra.

---

### 4️⃣ Máquina de Estados da Calculadora

A lógica segue uma **máquina de estados** simples com 5 variáveis:

| Variável | Tipo | Papel |
|---|---|---|
| `FDisplay` | `string` | Texto do número atual no visor |
| `FOperando` | `Double` | Primeiro número da operação |
| `FOperacao` | `string` | Operador selecionado (`+`, `−`, `×`, `÷`) |
| `FNovoNum` | `Boolean` | Próximo dígito começa número novo? |
| `FResultado` | `Boolean` | Acabou de calcular e exibir resultado? |

**Fluxo de uma operação `8 + 3 =`:**

```
[8]  → FDisplay='8', FNovoNum=False
[+]  → FOperando=8, FOperacao='+', FNovoNum=True, expressão='8 +'
[3]  → FDisplay='3', FNovoNum=False
[=]  → Calcular(8, 3, '+') = 11
       FDisplay='11', FResultado=True, expressão='8 + 3 ='
```

**Encadeamento de operações** (ex: `5 + 3 × 2`):

```pascal
procedure TFormCalculadora.FazOperacao(const Op: string);
begin
  // Se já existe operação pendente → calcula antes de registrar nova
  if (FOperacao <> '') and (not FNovoNum) then
  begin
    FOperando := Calcular(FOperando, ValAtual, FOperacao);
    FDisplay  := FmtNum(FOperando);
  end;
  FOperacao := Op;   // registra novo operador
end;
```

---

### 5️⃣ Paleta de Cores Retro-Moderna

Todas as cores são definidas como constantes (formato Delphi `$00_BB_GG_RR`):

```pascal
const
  { Fundo geral — cinza Windows 2000 }
  COR_CINZA   = TColor($00C8C8C8);

  { Display — creme claro com texto preto }
  COR_LCD_BG    = TColor($00D8DCC8);  // fundo creme
  COR_LCD_TEXTO = TColor($00101010);  // texto preto

  { Botões numéricos — cinza suave }
  COR_NUM_C1  = TColor($00EBEBEB);   // topo claro
  COR_NUM_C2  = TColor($00BEBEBE);   // base escuro

  { Botão = — aço azulado }
  COR_EQ_C1   = TColor($00B8C0C8);   // topo aço
  COR_EQ_C2   = TColor($006070A0);   // base azul steel
```

---

### 6️⃣ Suporte Completo a Teclado

A calculadora responde a **todas as teclas** sem nenhuma configuração extra:

```pascal
procedure TFormCalculadora.FormKeyPress(Sender: TObject; var Key: Char);
begin
  case Key of
    '0'..'9' : FazNumero(Key);
    '+':       FazOperacao('+');
    '-':       FazOperacao('−');
    '*':       FazOperacao('×');
    '/':       FazOperacao('÷');
    ',', '.':  FazDecimal;
    '=', #13:  FazIgual;       // Enter
    #27:       FazLimpar;      // Esc
    '%':       FazPorcento;
  end;
end;
```

---

## 🎮 Funcionalidades Completas

| Operação | Botão | Teclado |
|---|---|---|
| Dígitos | `0` – `9` | `0` – `9` |
| Soma | `+` | `+` |
| Subtração | `−` | `-` |
| Multiplicação | `×` | `*` |
| Divisão | `÷` | `/` |
| Resultado | `=` | `=` ou `Enter` |
| Limpar tudo | `C` | `Esc` |
| Apagar dígito | `⌫` | `Backspace` |
| Decimal | `,` | `,` ou `.` |
| Troca sinal | `±` | — |
| Porcentagem | `%` | `%` |

**Comportamentos especiais:**
- ✅ **Encadeamento** — `5 + 3 × 2` calcula corretamente em sequência
- ✅ **Divisão por zero** — exibe `Divisão por zero` na linha de expressão
- ✅ **Fonte adaptativa** — o número encolhe automaticamente se for longo
- ✅ **Estado de erro** — qualquer tecla numérica limpa o erro e recomeça

---

## 🧱 Requisitos

| Item | Versão mínima |
|---|---|
| **Delphi / RAD Studio** | XE2 ou superior |
| **Plataforma** | Win32 ou Win64 |
| **Sistema Operacional** | Windows 7 / 8 / 10 / 11 |
| **Dependências externas** | Nenhuma — 100% VCL nativa |

---

## 🚀 Como Compilar e Executar

```bash
# 1. Abra o arquivo de projeto no Delphi IDE
File → Open Project → Calculadora.dpr

# 2. Compile e execute
Pressione F9  (ou menu: Run → Run)

# 3. Pronto! A janela abrirá centralizada na tela
```

> 💡 **Dica:** Nenhuma instalação de componentes de terceiros é necessária.
> O projeto usa apenas a VCL padrão do Delphi.

---

## 🔬 Conceitos de Delphi Utilizados

| Conceito | Onde foi aplicado |
|---|---|
| **Herança** (`class(TCustomControl)`) | `TBotaoRetro` herda e sobrescreve `Paint` |
| **Override de métodos** | `Paint`, `MouseDown`, `MouseUp`, `CreateWnd` |
| **Mensagens do Windows** | `CM_MOUSEENTER`, `CM_MOUSELEAVE` via `message` |
| **WinAPI direta** | `CreateRoundRectRgn`, `SetWindowRgn`, `DrawText` |
| **Canvas manual** | `MoveTo`, `LineTo`, `RGB()` para o gradiente |
| **Criação dinâmica** | Todos os controles criados via código (sem DFM visual) |
| **Máquina de estados** | Lógica da calculadora com flags `Boolean` |
| **KeyPreview** | Captura de teclado global no formulário |
| **DoubleBuffered** | Elimina flickering no repaint dos botões |

---

## 📐 Diagrama de Layout

```
Form: 350 × 575 px
│
└── pnlFrame (340 × 565) — borda bvRaised
    ├── Faixa de acento (6px altura, cor bronze-escuro)
    ├── Título "◆ CALCULADORA DIGITAL" + "MODEL: DX-2000"
    ├── pnlLCD (324 × 122) — borda bvLowered
    │   ├── lblMarca      "DIGIT PRO" / "DX-2000"
    │   ├── Linha separadora fina (1px)
    │   ├── lblExpressao  "8 + 3 ="  (Consolas 11pt)
    │   └── lblDisplay    "65"       (Consolas Bold 34pt)
    ├── Separador horizontal (2px)
    └── Grade de botões 4 colunas × 5 linhas
        └── TBotaoRetro × 20  (74 × 68 px, espaçamento 8px)
```

---

## 📝 Licença

Este projeto foi desenvolvido para fins educacionais e de portfólio.
Livre para uso, estudo e modificação com os devidos créditos ao autor.

---

<div align="center">

## 💙 Créditos

**Desenvolvido com dedicação por**

# Leonardo Lemos

📧 **leolemosdevs@gmail.com**

*"O conhecimento se fortalece quando é compartilhado."*

---

Feito com ❤️ em **Delphi / Object Pascal**

</div>
