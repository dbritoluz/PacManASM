<div align="center">

# 🟡 PAC-MAN | Assembly ICMC

**Uma recriação jogável de Pac-Man desenvolvida em Assembly para o Processador ICMC.**

![Assembly](https://img.shields.io/badge/Linguagem-Assembly-275DFF?style=for-the-badge)
![ICMC](https://img.shields.io/badge/Arquitetura-Processador%20ICMC-F7C948?style=for-the-badge)
![Status](https://img.shields.io/badge/Status-Jog%C3%A1vel-22A66A?style=for-the-badge)

**Labirinto personalizado · Quatro fantasmas · Sistema de vidas · Pontuação · Telas de início, vitória e derrota**

</div>

---

## 🎮 Sobre o projeto

Este projeto recria a experiência de Pac-Man em uma **tela de 40 × 30 caracteres**, usando instruções Assembly do Processador ICMC e o **Simple Simulator**.

O objetivo é percorrer o labirinto, coletar todas as bolinhas e evitar os quatro fantasmas. A implementação reúne movimentação e colisão com paredes, atualização de pontuação, controle de vidas, comportamento de perseguição dos inimigos e telas personalizadas.

Além da programação, o projeto inclui **sprites 8 × 8 e telas desenhadas com o Gerador de Tela Assembly ICMC**, armazenados no `charmap.mif` e no código de desenho do jogo.

## ✨ Funcionalidades

- **Movimentação com WASD**, respeitando as paredes do labirinto.
- **Quatro fantasmas** com sprites e cores próprios e lógica de movimentação/perseguição.
- **Coleta de bolinhas** e atualização de pontuação em tempo de jogo.
- **Três vidas**, detecção de colisões e reposicionamento após sofrer dano.
- **Pausa e reinício** por teclado.
- **Condição de vitória** ao coletar todas as bolinhas e **Game Over** ao perder todas as vidas.
- **Telas de início, vitória e derrota** criadas visualmente e integradas ao Assembly.
- **Labirinto azul e personagens personalizados** por meio de caracteres gráficos 8 × 8.

## 🕹️ Controles

| Tecla | Ação |
| :---: | --- |
| `W` | Mover para cima |
| `A` | Mover para a esquerda |
| `S` | Mover para baixo |
| `D` | Mover para a direita |
| `P` | Pausar / continuar |
| `R` | Reiniciar / voltar à tela inicial |
| `Q` | Sair |
| `Espaço` | Iniciar uma partida pela tela inicial |

> **Objetivo:** coletar todas as bolinhas sem perder as três vidas.

## 📸 Visual do jogo

As capturas de tela do projeto estão disponíveis na pasta **[`screenshots/`](./screenshots/)**. Ela apresenta o resultado visual do jogo e das telas criadas no gerador.

## 🚀 Como executar

Este projeto utiliza **Assembly específico do Processador ICMC**: ele não é executável diretamente no terminal e não é equivalente a Assembly x86/NASM.

1. Prepare o ambiente do **Processador ICMC / Simple Simulator**, com o montador e o simulador compatíveis.
2. Faça o download do repositório ou clone-o:

   ```bash
   git clone https://github.com/dbritoluz/PacManASM.git
   ```

3. Use o arquivo **`PACMAN.asm`** como código-fonte principal.
4. **Coloque o `charmap.mif` personalizado no local de onde o simulador carrega o mapa de caracteres**. Esse passo é essencial: sem ele, as telas e os sprites personalizados podem não aparecer corretamente.
5. Monte o código com o ambiente ICMC e execute-o no Simple Simulator. No ambiente configurado para este projeto, a compilação/execução é acionada pelo atalho **F7** no Sublime Text.
6. Na tela inicial, pressione **Espaço** para começar.

> O atalho F7 depende da configuração local do editor e das ferramentas de montagem/simulação.

## 🧠 Implementação

### Mapa e colisões

O labirinto é representado internamente por um vetor de **1.200 posições** (`40 × 30`). Os símbolos lógicos permitem identificar paredes, corredores e bolinhas; na renderização, as paredes são exibidas com um caractere personalizado, sem modificar a lógica de colisões.

### Fantasmas

Os quatro fantasmas possuem posições próprias e uma rotina de decisão de movimento. A lógica considera a posição do Pac-Man e emprega uma avaliação de distância para orientar a perseguição, além de verificações para impedir movimentos inválidos pelas paredes.

### Sprites e telas

Os personagens usam caracteres gráficos de **8 × 8 pixels** definidos no `charmap.mif`. O jogo alterna sprites do Pac-Man conforme ele se movimenta. As telas ilustradas de início, vitória e Game Over foram criadas com o **Gerador de Tela Assembly ICMC** e incorporadas à implementação final.

## 📁 Estrutura do repositório

```text
PacManASM/
├── PACMAN.asm       # Código principal e lógica do jogo
├── charmap.mif      # Caracteres e sprites personalizados
├── telas/           # Telas criadas no gerador
├── screenshots/     # Capturas do jogo
└── README.md        # Documentação
```

## 🛠️ Tecnologias e ferramentas

- **Assembly — Processador ICMC**
- **Simple Simulator** — execução e testes
- **Sublime Text** — edição e montagem no ambiente configurado
- **Gerador de Tela Assembly ICMC** — criação de caracteres e telas
- **Git e GitHub** — versionamento e publicação

## 🎬 Demonstração do jogo

Confira o vídeo de apresentação do Pac-Man desenvolvido em Assembly para o Processador ICMC.

[▶️ Assistir à demonstração completa](./PacMan_ICMC_apresentacao.mp4)

O vídeo apresenta a jogabilidade, a inteligência artificial dos quatro fantasmas, o sistema de pontuação, as vidas e a implementação em Assembly.

## 🎓 Aprendizados

O desenvolvimento permitiu aplicar conceitos de **arquitetura de computadores e programação de baixo nível**, incluindo uso de registradores, memória, desvios condicionais, sub-rotinas, entrada de teclado, representação do estado do jogo e atualização gráfica por caracteres.

Também envolveu depuração incremental de colisões, temporização dos movimentos e integração entre recursos visuais e lógica de jogo.

---

<div align="center">

**Projeto educacional inspirado no clássico Pac-Man.**

[📂 Ver código-fonte](./PACMAN.asm) · [🎨 Ver telas](./telas/) · [🖼️ Ver capturas](./screenshots/)

</div>
