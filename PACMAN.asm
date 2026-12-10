; ================================================================================
; GUIA DE LEITURA - COMENTARIOS DIDATICOS ADICIONADOS SEM ALTERAR O JOGO
; ================================================================================
; Este arquivo preserva integralmente todas as linhas originais de codigo e dados.
; Foram INSERIDAS apenas linhas iniciadas por ponto e virgula (;).
; A explicacao abaixo e para leitura/avaliacao; os comentarios nao sao executados.
;
; ARQUITETURA: processador ICMC, palavras de 16 bits, registradores R0..R7.
; TELA: 40 colunas x 30 linhas = 1200 enderecos lineares (0..1199).
; ENDERECAMENTO: posicao = linha*40 + coluna; cima = -40; baixo = +40;
; direita = +1; esquerda = -1.
; MAPA LOGICO: # parede; . bolinha; espaco corredor livre.
; VIDEO: OUTCHAR usa caractere + (indice_de_cor * 256).
; PAREDE AZUL: sprite 7 + 12*256 = 3079; Pac-Man: sprites 1 e 2 amarelos.
; FANTASMAS: indices 3 (vermelho), 10 (rosa), 5 (ciano), 6 (oliva).
; PILHA: CALL/RTS e PUSH/POP; a ordem inversa dos POP evita corromper estado.
; AI: cada inimigo escolhe entre vizinhos validos pela distancia de Manhattan.
; CONTROLES: Espaco inicia, WASD move, P pausa, R reinicia e Q encerra.
; IMPORTANTE: telas armazenadas em pares (indice de video, glifo+cor).
; Sao guardadas somente celulas visiveis; 65534 marca o fim de cada vetor.
; Cada static preserva EXATAMENTE seu valor original e nao deve ser editado.
; ================================================================================

; ================================================================
; PAC-MAN ICMC - JOGO COMPLETO (candidato a validacao no simulador)
; Tela 40x30 | WASD mover | P pausar | R reiniciar | Q sair
; Quatro fantasmas, pontos, 3 vidas, respawn, vitoria e derrota.
; Sprites personalizados: indices 1 e 2 (Pac-Man); 3 a 6 (fantasmas).
; ================================================================

; Salto incondicional para inicio; nao empilha endereco de retorno.
JMP inicio

; VARIAVEL mapa: Vetor de 1200 celulas logicas: uma posicao para cada coluna/linha da tela 40x30. Guarda # para parede, . para bolinha e espaco para livre.
mapa: var #1200
; VARIAVEL pontos: Quantidade acumulada de bolinhas coletadas pelo Pac-Man; incrementada ao consumir um ponto.
pontos: var #1
; VARIAVEL restantes: Numero de bolinhas ainda presentes no mapa; quando chega a zero o jogo entra na tela de vitoria.
restantes: var #1
; VARIAVEL vidas: Vidas disponiveis, inicializadas em tres e reduzidas quando ocorre contato com fantasma.
vidas: var #1
; VARIAVEL estadoJogo: Estado da pausa: 0 = em execucao; 1 = pausado. A tela permanece visivel durante a pausa.
estadoJogo: var #1
; VARIAVEL posPacman: Indice linear atual do Pac-Man na tela 40x30; posicao = linha*40 + coluna.
posPacman: var #1
; VARIAVEL direcaoPacman: Ultimo sentido do Pac-Man: 0 cima, 1 direita, 2 baixo, 3 esquerda; alimenta a antecipacao do fantasma rosa.
direcaoPacman: var #1
; VARIAVEL spritePacman: Indice do caractere personalizado: 1 ou 2, alternado apos movimento valido para simular a boca abrindo/fechando.
spritePacman: var #1     ; alterna entre 1 e 2 a cada movimento valido
; VARIAVEL contadorFantasma: Contador rapido dos inimigos. Vai ate 2000 antes de incrementar o contador lento.
contadorFantasma: var #1
; VARIAVEL contadorFantasmaLento: Contador lento, de 0 a 50 ciclos do contador rapido, usado para cadenciar a movimentacao dos fantasmas.
contadorFantasmaLento: var #1
; VARIAVEL contadorPacman: Intervalo de espera entre movimentos validos do Pac-Man; evita que uma tecla gere muitos passos.
contadorPacman: var #1
; VARIAVEL faseIA: Fase periodica de comportamento dos inimigos; alterna patrulha e perseguicao nos fantasmas 2 e 3.
faseIA: var #1
; VARIAVEL flagDano: Sinalizador de colisao: 1 quando Pac-Man e fantasma entram em contato; evita aplicar o dano no meio de uma sub-rotina.
flagDano: var #1

; VARIAVEL posFantasmas: Vetor de quatro posicoes lineares atuais (indices 0..3), uma para cada fantasma.
posFantasmas: var #4
; VARIAVEL antFantasmas: Vetor de quatro posicoes anteriores. Permite evitar retorno imediato na escolha de caminho.
antFantasmas: var #4
; VARIAVEL indiceFantasma: Indice (0..3) do fantasma atualmente processado; exclui o proprio fantasma do teste de ocupacao.
indiceFantasma: var #1
; VARIAVEL posAtualFantasma: Copia em memoria da posicao do fantasma em processamento; facilita o uso nas sub-rotinas de busca.
posAtualFantasma: var #1
; VARIAVEL posAnteriorFantasma: Copia da posicao anterior do mesmo fantasma, usada para impedir ida e volta repetitiva.
posAnteriorFantasma: var #1
; VARIAVEL melhorPosFantasma: Melhor posicao candidata encontrada dentre os vizinhos validos do fantasma.
melhorPosFantasma: var #1
; VARIAVEL melhorDistFantasma: Menor distancia Manhattan encontrada ate agora; inicia com valor alto (32767).
melhorDistFantasma: var #1
; VARIAVEL alvoFantasma: Posicao-alvo de um inimigo: pode ser a do jogador, uma posicao antecipada ou um canto fixo.
alvoFantasma: var #1
; VARIAVEL candidatoFantasma: Variavel auxiliar reservada para um possivel candidato de movimento; nao e usada nas rotinas ativas desta versao.
candidatoFantasma: var #1
; VARIAVEL qtdTentativas: Variavel auxiliar reservada; nao participa do fluxo ativo de movimentacao nesta versao.
qtdTentativas: var #1

; TEXTO textoTitulo: Titulo exibido pelo HUD durante o jogo.
textoTitulo: string "PAC-MAN ICMC"
; TEXTO textoScore: Rotulo do placar.
textoScore: string "SCORE:"
; TEXTO textoVidas: Rotulo das vidas restantes.
textoVidas: string "VIDAS:"
; TEXTO textoRest: Rotulo das bolinhas pendentes.
textoRest: string "REST:"
; TEXTO textoInicio: Texto legado do menu; a tela atual usa os dados do gerador e nao este texto.
textoInicio: string " PAC-MAN ICMC - JOGO DE ASSEMBLY "
; TEXTO textoInstrucoes: Texto legado com comandos; os controles da tela inicial foram desenhados no gerador.
textoInstrucoes: string "WASD: MOVER   P: PAUSA   R: REINICIA"
; TEXTO textoPressione: Texto legado solicitando Espaco; a rotina esperaInicio continua lendo a tecla.
textoPressione: string "PRESSIONE ESPACO PARA INICIAR"
; TEXTO textoPausa: Mensagem temporaria exibida ao pausar durante uma partida.
textoPausa: string "PAUSADO - P PARA CONTINUAR"
; TEXTO textoVitoria: Texto legado de vitoria; substituido visualmente pela tela exportada.
textoVitoria: string "VOCE VENCEU! R PARA REINICIAR"
; TEXTO textoDerrota: Texto legado de derrota; substituido visualmente pela tela exportada.
textoDerrota: string "GAME OVER! R PARA REINICIAR"
; TEXTO textoAjuda: Rodape de comandos mostrado durante a partida.
textoAjuda: string "WASD MOVE  P PAUSA  R REINICIA  Q SAI"

; ----------------------------------------------------------------
; ROTULO: inicio
; FINALIDADE: Entrada do programa apos JMP inicial. Configura registradores de uso frequente e desenha a tela de abertura criada no Gerador de Tela.
; ----------------------------------------------------------------
inicio:
    ; Carrega em R4 valor imediato #1; LOADN nao consulta a memoria nesse instante.
    LOADN R4, #1
    ; Carrega em R5 largura da linha da tela; LOADN nao consulta a memoria nesse instante.
    LOADN R5, #40
    ; Carrega em R6 endereco de memoria do simbolo mapa; LOADN nao consulta a memoria nesse instante.
    LOADN R6, #mapa
    ; Limpa a tela antes de desenhar os elementos do menu.
    ; Chama a sub-rotina limpaTelaVisual; endereco de retorno vai para a pilha.
    CALL limpaTelaVisual
    ; Chama a sub-rotina imprimeTelaInicioPersonalizada; endereco de retorno vai para a pilha.
    CALL imprimeTelaInicioPersonalizada

; ----------------------------------------------------------------
; ROTULO: esperaInicio
; FINALIDADE: Laco de menu: le teclado ate Espaco iniciar ou q encerrar. Outros caracteres sao ignorados.
; ----------------------------------------------------------------
esperaInicio:
    ; Le entrada do teclado para R0; sem tecla disponivel, a rotina segue sem bloquear.
    INCHAR R0
    ; Carrega em R1 tecla Espaco; LOADN nao consulta a memoria nesse instante.
    LOADN R1, #' '
    ; Compara R0 e R1 e atualiza flags usadas por JEQ/JNE/JLE.
    CMP R0, R1
    ; Desvia para comecaPartida quando o resultado da comparacao anterior indica igualdade.
    JEQ comecaPartida
    ; Carrega em R1 tecla Q; LOADN nao consulta a memoria nesse instante.
    LOADN R1, #'q'
    ; Compara R0 e R1 e atualiza flags usadas por JEQ/JNE/JLE.
    CMP R0, R1
    ; Desvia para encerrarJogo quando o resultado da comparacao anterior indica igualdade.
    JEQ encerrarJogo
    ; Salto incondicional para esperaInicio; nao empilha endereco de retorno.
    JMP esperaInicio

; ----------------------------------------------------------------
; ROTULO: comecaPartida
; FINALIDADE: Recarrega constantes de tela e salta para a montagem do mapa e inicio da partida.
; ----------------------------------------------------------------
comecaPartida:
    ; Carrega em R4 valor imediato #1; LOADN nao consulta a memoria nesse instante.
    LOADN R4, #1
    ; Carrega em R5 largura da linha da tela; LOADN nao consulta a memoria nesse instante.
    LOADN R5, #40
    ; Carrega em R6 endereco de memoria do simbolo mapa; LOADN nao consulta a memoria nesse instante.
    LOADN R6, #mapa
    ; Salto incondicional para main; nao empilha endereco de retorno.
    JMP main

; ----------------------------------------------------------------
; ROTULO: main
; FINALIDADE: Inicializacao do tabuleiro. R4=1, R5=40 e R6=endereco-base de mapa; usados por rotinas de desenho e colisao.
; ----------------------------------------------------------------
main:
    ; Constantes utilizadas no desenho
    ; Carrega em R4 valor imediato #1; LOADN nao consulta a memoria nesse instante.
    LOADN R4, #1
    ; Carrega em R5 largura da linha da tela; LOADN nao consulta a memoria nesse instante.
    LOADN R5, #40
    ; Carrega em R6 endereco de memoria do simbolo mapa; LOADN nao consulta a memoria nesse instante.
    LOADN R6, #mapa

    ; Inicializa o mapa com espacos
    ; Carrega em R0 tecla Espaco; LOADN nao consulta a memoria nesse instante.
    LOADN R0, #' '
    ; Carrega em R1 valor imediato #0; LOADN nao consulta a memoria nesse instante.
    LOADN R1, #0
    ; Carrega em R2 total de celulas (40x30); LOADN nao consulta a memoria nesse instante.
    LOADN R2, #1200

; ----------------------------------------------------------------
; ROTULO: limpaMapa
; FINALIDADE: Preenche as 1200 celulas logicas com espacos antes de desenhar o novo labirinto.
; ----------------------------------------------------------------
limpaMapa:
    ; Compara R1 e R2 e atualiza flags usadas por JEQ/JNE/JLE.
    CMP R1, R2
    ; Desvia para iniciaMapa quando o resultado da comparacao anterior indica igualdade.
    JEQ iniciaMapa

    ; Chama a sub-rotina gravaCelula; endereco de retorno vai para a pilha.
    CALL gravaCelula
    ; Soma R1 + R4, salvando o resultado em R1.
    ADD R1, R1, R4
    ; Salto incondicional para limpaMapa; nao empilha endereco de retorno.
    JMP limpaMapa

; =========================================
; PAREDES EXTERNAS
; =========================================

; ----------------------------------------------------------------
; ROTULO: iniciaMapa
; FINALIDADE: Constroi paredes externas e internas usando simbolo logico #, independente do sprite azul visto na tela.
; ----------------------------------------------------------------
iniciaMapa:
    ; Carrega em R0 simbolo logico de parede; LOADN nao consulta a memoria nesse instante.
    LOADN R0, #'#'

    ; Parede superior
    ; Carrega em R1 valor imediato #201; LOADN nao consulta a memoria nesse instante.
    LOADN R1, #201
    ; Carrega em R2 valor imediato #239; LOADN nao consulta a memoria nesse instante.
    LOADN R2, #239
    ; Chama a sub-rotina linhaHorizontal; endereco de retorno vai para a pilha.
    CALL linhaHorizontal

    ; Parede inferior
    ; Carrega em R1 valor imediato #961; LOADN nao consulta a memoria nesse instante.
    LOADN R1, #961
    ; Carrega em R2 valor imediato #999; LOADN nao consulta a memoria nesse instante.
    LOADN R2, #999
    ; Chama a sub-rotina linhaHorizontal; endereco de retorno vai para a pilha.
    CALL linhaHorizontal

    ; Parede esquerda
    ; Carrega em R1 valor imediato #241; LOADN nao consulta a memoria nesse instante.
    LOADN R1, #241
    ; Carrega em R2 valor imediato #961; LOADN nao consulta a memoria nesse instante.
    LOADN R2, #961
    ; Chama a sub-rotina linhaVertical; endereco de retorno vai para a pilha.
    CALL linhaVertical

    ; Parede direita
    ; Carrega em R1 valor imediato #278; LOADN nao consulta a memoria nesse instante.
    LOADN R1, #278
    ; Carrega em R2 valor imediato #998; LOADN nao consulta a memoria nesse instante.
    LOADN R2, #998
    ; Chama a sub-rotina linhaVertical; endereco de retorno vai para a pilha.
    CALL linhaVertical

; =========================================
; PAREDES INTERNAS
; =========================================

    ; Regiao superior
    ; Carrega em R1 valor imediato #324; LOADN nao consulta a memoria nesse instante.
    LOADN R1, #324
    ; Carrega em R2 valor imediato #334; LOADN nao consulta a memoria nesse instante.
    LOADN R2, #334
    ; Chama a sub-rotina linhaHorizontal; endereco de retorno vai para a pilha.
    CALL linhaHorizontal

    ; Carrega em R1 valor imediato #346; LOADN nao consulta a memoria nesse instante.
    LOADN R1, #346
    ; Carrega em R2 valor imediato #356; LOADN nao consulta a memoria nesse instante.
    LOADN R2, #356
    ; Chama a sub-rotina linhaHorizontal; endereco de retorno vai para a pilha.
    CALL linhaHorizontal

    ; Carrega em R1 valor imediato #444; LOADN nao consulta a memoria nesse instante.
    LOADN R1, #444
    ; Carrega em R2 valor imediato #453; LOADN nao consulta a memoria nesse instante.
    LOADN R2, #453
    ; Chama a sub-rotina linhaHorizontal; endereco de retorno vai para a pilha.
    CALL linhaHorizontal

    ; Carrega em R1 valor imediato #467; LOADN nao consulta a memoria nesse instante.
    LOADN R1, #467
    ; Carrega em R2 valor imediato #476; LOADN nao consulta a memoria nesse instante.
    LOADN R2, #476
    ; Chama a sub-rotina linhaHorizontal; endereco de retorno vai para a pilha.
    CALL linhaHorizontal

    ; Regiao inferior
    ; Carrega em R1 valor imediato #724; LOADN nao consulta a memoria nesse instante.
    LOADN R1, #724
    ; Carrega em R2 valor imediato #733; LOADN nao consulta a memoria nesse instante.
    LOADN R2, #733
    ; Chama a sub-rotina linhaHorizontal; endereco de retorno vai para a pilha.
    CALL linhaHorizontal

    ; Carrega em R1 valor imediato #747; LOADN nao consulta a memoria nesse instante.
    LOADN R1, #747
    ; Carrega em R2 valor imediato #756; LOADN nao consulta a memoria nesse instante.
    LOADN R2, #756
    ; Chama a sub-rotina linhaHorizontal; endereco de retorno vai para a pilha.
    CALL linhaHorizontal

    ; Carrega em R1 valor imediato #844; LOADN nao consulta a memoria nesse instante.
    LOADN R1, #844
    ; Carrega em R2 valor imediato #854; LOADN nao consulta a memoria nesse instante.
    LOADN R2, #854
    ; Chama a sub-rotina linhaHorizontal; endereco de retorno vai para a pilha.
    CALL linhaHorizontal

    ; Carrega em R1 valor imediato #866; LOADN nao consulta a memoria nesse instante.
    LOADN R1, #866
    ; Carrega em R2 valor imediato #876; LOADN nao consulta a memoria nesse instante.
    LOADN R2, #876
    ; Chama a sub-rotina linhaHorizontal; endereco de retorno vai para a pilha.
    CALL linhaHorizontal

    ; Divisorias verticais
    ; Carrega em R1 valor imediato #489; LOADN nao consulta a memoria nesse instante.
    LOADN R1, #489
    ; Carrega em R2 valor imediato #689; LOADN nao consulta a memoria nesse instante.
    LOADN R2, #689
    ; Chama a sub-rotina linhaVertical; endereco de retorno vai para a pilha.
    CALL linhaVertical

    ; Carrega em R1 valor imediato #510; LOADN nao consulta a memoria nesse instante.
    LOADN R1, #510
    ; Carrega em R2 valor imediato #710; LOADN nao consulta a memoria nesse instante.
    LOADN R2, #710
    ; Chama a sub-rotina linhaVertical; endereco de retorno vai para a pilha.
    CALL linhaVertical

; =========================================
; CASA DOS FANTASMAS
; =========================================

    ; Parede superior com abertura
    ; Carrega em R1 valor imediato #496; LOADN nao consulta a memoria nesse instante.
    LOADN R1, #496
    ; Carrega em R2 valor imediato #499; LOADN nao consulta a memoria nesse instante.
    LOADN R2, #499
    ; Chama a sub-rotina linhaHorizontal; endereco de retorno vai para a pilha.
    CALL linhaHorizontal

    ; Carrega em R1 valor imediato #501; LOADN nao consulta a memoria nesse instante.
    LOADN R1, #501
    ; Carrega em R2 valor imediato #504; LOADN nao consulta a memoria nesse instante.
    LOADN R2, #504
    ; Chama a sub-rotina linhaHorizontal; endereco de retorno vai para a pilha.
    CALL linhaHorizontal

    ; Parede inferior
    ; Carrega em R1 valor imediato #616; LOADN nao consulta a memoria nesse instante.
    LOADN R1, #616
    ; Carrega em R2 valor imediato #624; LOADN nao consulta a memoria nesse instante.
    LOADN R2, #624
    ; Chama a sub-rotina linhaHorizontal; endereco de retorno vai para a pilha.
    CALL linhaHorizontal

    ; Laterais
    ; Carrega em R1 valor imediato #536; LOADN nao consulta a memoria nesse instante.
    LOADN R1, #536
    ; Carrega em R2 valor imediato #616; LOADN nao consulta a memoria nesse instante.
    LOADN R2, #616
    ; Chama a sub-rotina linhaVertical; endereco de retorno vai para a pilha.
    CALL linhaVertical

    ; Carrega em R1 valor imediato #543; LOADN nao consulta a memoria nesse instante.
    LOADN R1, #543
    ; Carrega em R2 valor imediato #623; LOADN nao consulta a memoria nesse instante.
    LOADN R2, #623
    ; Chama a sub-rotina linhaVertical; endereco de retorno vai para a pilha.
    CALL linhaVertical

    ; Preenche os corredores
    ; Salto incondicional para preparaPontos; nao empilha endereco de retorno.
    JMP preparaPontos

; =========================================
; BOLINHAS PELOS CORREDORES
; =========================================

; ----------------------------------------------------------------
; ROTULO: preparaPontos
; FINALIDADE: Percorre os corredores e prepara a populacao de bolinhas.
; ----------------------------------------------------------------
preparaPontos:
    ; Inicio da primeira linha interna
    ; Carrega em R3 valor imediato #240; LOADN nao consulta a memoria nesse instante.
    LOADN R3, #240

; ----------------------------------------------------------------
; ROTULO: proximaLinha
; FINALIDADE: Define inicio e fim das colunas de uma linha, avancando depois em passos de 40.
; ----------------------------------------------------------------
proximaLinha:
    ; Carrega em R7 valor imediato #960; LOADN nao consulta a memoria nesse instante.
    LOADN R7, #960
    ; Compara R3 e R7 e atualiza flags usadas por JEQ/JNE/JLE.
    CMP R3, R7
    ; Desvia para limpaCasa quando o resultado da comparacao anterior indica igualdade.
    JEQ limpaCasa

    ; Colunas 2 ate 37
    ; Copia conteudo de R3 para R1, preservando a origem.
    MOV R1, R3
    ; Carrega em R7 valor imediato #2; LOADN nao consulta a memoria nesse instante.
    LOADN R7, #2
    ; Soma R1 + R7, salvando o resultado em R1.
    ADD R1, R1, R7

    ; Copia conteudo de R3 para R2, preservando a origem.
    MOV R2, R3
    ; Carrega em R7 valor imediato #38; LOADN nao consulta a memoria nesse instante.
    LOADN R7, #38
    ; Soma R2 + R7, salvando o resultado em R2.
    ADD R2, R2, R7

; ----------------------------------------------------------------
; ROTULO: preencheLinha
; FINALIDADE: Le o conteudo logico: so coloca ponto quando a celula nao contem uma parede.
; ----------------------------------------------------------------
preencheLinha:
    ; Compara R1 e R2 e atualiza flags usadas por JEQ/JNE/JLE.
    CMP R1, R2
    ; Desvia para avancaLinha quando o resultado da comparacao anterior indica igualdade.
    JEQ avancaLinha

    ; Consulta o conteudo do mapa
    ; Copia conteudo de R6 para R7, preservando a origem.
    MOV R7, R6
    ; Soma R7 + R1, salvando o resultado em R7.
    ADD R7, R7, R1
    ; Le indiretamente memoria[R7] e copia o valor para R0.
    LOADI R0, R7

    ; Nao coloca ponto sobre paredes
    ; Carrega em R7 simbolo logico de parede; LOADN nao consulta a memoria nesse instante.
    LOADN R7, #'#'
    ; Compara R0 e R7 e atualiza flags usadas por JEQ/JNE/JLE.
    CMP R0, R7
    ; Desvia para pulaCelula quando o resultado da comparacao anterior indica igualdade.
    JEQ pulaCelula

    ; Carrega em R0 simbolo de ponto/bolinha; LOADN nao consulta a memoria nesse instante.
    LOADN R0, #'.'
    ; Chama a sub-rotina gravaCelula; endereco de retorno vai para a pilha.
    CALL gravaCelula

; ----------------------------------------------------------------
; ROTULO: pulaCelula
; FINALIDADE: Nao sobrepoe bolinha a parede; apenas avanca o cursor horizontal.
; ----------------------------------------------------------------
pulaCelula:
    ; Soma R1 + R4, salvando o resultado em R1.
    ADD R1, R1, R4
    ; Salto incondicional para preencheLinha; nao empilha endereco de retorno.
    JMP preencheLinha

; ----------------------------------------------------------------
; ROTULO: avancaLinha
; FINALIDADE: Soma largura 40 ao inicio atual e passa para a proxima linha.
; ----------------------------------------------------------------
avancaLinha:
    ; Soma R3 + R5, salvando o resultado em R3.
    ADD R3, R3, R5
    ; Salto incondicional para proximaLinha; nao empilha endereco de retorno.
    JMP proximaLinha

; =========================================
; LIMPEZA DA CASA DOS FANTASMAS
; =========================================

; ----------------------------------------------------------------
; ROTULO: limpaCasa
; FINALIDADE: Apaga pontos de dentro da casa dos fantasmas para deixa-la livre para o movimento inicial.
; ----------------------------------------------------------------
limpaCasa:
    ; Carrega em R0 tecla Espaco; LOADN nao consulta a memoria nesse instante.
    LOADN R0, #' '

    ; Interior da primeira linha
    ; Carrega em R1 valor imediato #537; LOADN nao consulta a memoria nesse instante.
    LOADN R1, #537
    ; Carrega em R2 valor imediato #543; LOADN nao consulta a memoria nesse instante.
    LOADN R2, #543
    ; Chama a sub-rotina linhaHorizontal; endereco de retorno vai para a pilha.
    CALL linhaHorizontal

    ; Interior da segunda linha
    ; Carrega em R1 valor imediato #577; LOADN nao consulta a memoria nesse instante.
    LOADN R1, #577
    ; Carrega em R2 valor imediato #583; LOADN nao consulta a memoria nesse instante.
    LOADN R2, #583
    ; Chama a sub-rotina linhaHorizontal; endereco de retorno vai para a pilha.
    CALL linhaHorizontal

; =========================================
; POSICAO INICIAL DO PAC-MAN
; =========================================


; =========================================
; ETAPA 6B - MOVIMENTACAO E PONTUACAO
; =========================================


; ================================================================
; INICIALIZACAO DA PARTIDA
; ================================================================
; ----------------------------------------------------------------
; ROTULO: preparaPacman
; FINALIDADE: Zera contadores, pontos e flags; define tres vidas, posicao 780 e sprite inicial; conta bolinhas e desenha personagens.
; ----------------------------------------------------------------
preparaPacman:
    ; Carrega em R0 valor imediato #0; LOADN nao consulta a memoria nesse instante.
    LOADN R0, #0
    ; Armazena o valor de R0 na variavel pontos.
    STORE pontos, R0
    ; Armazena o valor de R0 na variavel estadoJogo.
    STORE estadoJogo, R0
    ; Armazena o valor de R0 na variavel faseIA.
    STORE faseIA, R0
    ; Armazena o valor de R0 na variavel contadorFantasma.
    STORE contadorFantasma, R0
    ; Armazena o valor de R0 na variavel contadorFantasmaLento.
    STORE contadorFantasmaLento, R0
    ; Armazena o valor de R0 na variavel contadorPacman.
    STORE contadorPacman, R0
    ; Armazena o valor de R0 na variavel flagDano.
    STORE flagDano, R0
    ; Carrega em R0 valor imediato #3; LOADN nao consulta a memoria nesse instante.
    LOADN R0, #3
    ; Armazena o valor de R0 na variavel vidas.
    STORE vidas, R0
    ; Carrega em R0 valor imediato #780; LOADN nao consulta a memoria nesse instante.
    LOADN R0, #780
    ; Armazena o valor de R0 na variavel posPacman.
    STORE posPacman, R0
    ; Carrega em R0 valor imediato #0; LOADN nao consulta a memoria nesse instante.
    LOADN R0, #0
    ; Armazena o valor de R0 na variavel direcaoPacman.
    STORE direcaoPacman, R0
    ; Carrega em R0 valor imediato #1; LOADN nao consulta a memoria nesse instante.
    LOADN R0, #1
    ; Armazena o valor de R0 na variavel spritePacman.
    STORE spritePacman, R0
    ; Remove o ponto da casa inicial
    ; Carrega em R7 endereco de memoria do simbolo mapa; LOADN nao consulta a memoria nesse instante.
    LOADN R7, #mapa
    ; Carrega em R0 valor imediato #780; LOADN nao consulta a memoria nesse instante.
    LOADN R0, #780
    ; Soma R7 + R0, salvando o resultado em R7.
    ADD R7, R7, R0
    ; Carrega em R0 tecla Espaco; LOADN nao consulta a memoria nesse instante.
    LOADN R0, #' '
    ; Escreve R0 na memoria apontada por R7; acesso indireto.
    STOREI R7, R0
    ; Conta pontos existentes, para detectar vitoria
    ; Chama a sub-rotina contaBolinhas; endereco de retorno vai para a pilha.
    CALL contaBolinhas
    ; Chama a sub-rotina iniciaFantasmas; endereco de retorno vai para a pilha.
    CALL iniciaFantasmas
    ; Chama a sub-rotina desenhaHUD; endereco de retorno vai para a pilha.
    CALL desenhaHUD
    ; Chama a sub-rotina desenhaPacman; endereco de retorno vai para a pilha.
    CALL desenhaPacman
    ; Chama a sub-rotina desenhaTodosFantasmas; endereco de retorno vai para a pilha.
    CALL desenhaTodosFantasmas

; ================================================================
; LOOP PRINCIPAL COM TECLADO NAO BLOQUEANTE E DOIS COOLDOWNS
; ================================================================
; ----------------------------------------------------------------
; ROTULO: loopJogo
; FINALIDADE: Laco principal nao bloqueante; trata teclado, reinicio, saida, pausa e temporizadores.
; ----------------------------------------------------------------
loopJogo:
    ; Le entrada do teclado para R0; sem tecla disponivel, a rotina segue sem bloquear.
    INCHAR R0
    ; Carrega em R1 tecla Q; LOADN nao consulta a memoria nesse instante.
    LOADN R1, #'q'
    ; Compara R0 e R1 e atualiza flags usadas por JEQ/JNE/JLE.
    CMP R0, R1
    ; Desvia para encerrarJogo quando o resultado da comparacao anterior indica igualdade.
    JEQ encerrarJogo
    ; Carrega em R1 tecla R; LOADN nao consulta a memoria nesse instante.
    LOADN R1, #'r'
    ; Compara R0 e R1 e atualiza flags usadas por JEQ/JNE/JLE.
    CMP R0, R1
    ; Desvia para inicio quando o resultado da comparacao anterior indica igualdade.
    JEQ inicio
    ; Carrega em R1 tecla P; LOADN nao consulta a memoria nesse instante.
    LOADN R1, #'p'
    ; Compara R0 e R1 e atualiza flags usadas por JEQ/JNE/JLE.
    CMP R0, R1
    ; Desvia para alternaPausa quando o resultado da comparacao anterior indica igualdade.
    JEQ alternaPausa

    ; Le a variavel de memoria estadoJogo e coloca seu conteudo em R1.
    LOAD R1, estadoJogo
    ; Carrega em R2 valor imediato #0; LOADN nao consulta a memoria nesse instante.
    LOADN R2, #0
    ; Compara R1 e R2 e atualiza flags usadas por JEQ/JNE/JLE.
    CMP R1, R2
    ; Desvia para cicloPausado quando o resultado da comparacao anterior indica diferenca.
    JNE cicloPausado

    ; Le comando apenas quando terminou intervalo do Pac-Man
    ; Le a variavel de memoria contadorPacman e coloca seu conteudo em R1.
    LOAD R1, contadorPacman
    ; Carrega em R2 valor imediato #0; LOADN nao consulta a memoria nesse instante.
    LOADN R2, #0
    ; Compara R1 e R2 e atualiza flags usadas por JEQ/JNE/JLE.
    CMP R1, R2
    ; Desvia para recebeComando quando o resultado da comparacao anterior indica igualdade.
    JEQ recebeComando
    ; Decrementa R1 em uma unidade; utilizado em contadores, vidas ou deslocamento para esquerda.
    DEC R1
    ; Armazena o valor de R1 na variavel contadorPacman.
    STORE contadorPacman, R1
    ; Salto incondicional para relogioInimigos; nao empilha endereco de retorno.
    JMP relogioInimigos

; ----------------------------------------------------------------
; ROTULO: recebeComando
; FINALIDADE: Compara a tecla recebida com WASD e direciona para calcular o deslocamento do Pac-Man.
; ----------------------------------------------------------------
recebeComando:
    ; Carrega em R1 tecla W; LOADN nao consulta a memoria nesse instante.
    LOADN R1, #'w'
    ; Compara R0 e R1 e atualiza flags usadas por JEQ/JNE/JLE.
    CMP R0, R1
    ; Desvia para andaCima quando o resultado da comparacao anterior indica igualdade.
    JEQ andaCima
    ; Carrega em R1 tecla S; LOADN nao consulta a memoria nesse instante.
    LOADN R1, #'s'
    ; Compara R0 e R1 e atualiza flags usadas por JEQ/JNE/JLE.
    CMP R0, R1
    ; Desvia para andaBaixo quando o resultado da comparacao anterior indica igualdade.
    JEQ andaBaixo
    ; Carrega em R1 tecla A; LOADN nao consulta a memoria nesse instante.
    LOADN R1, #'a'
    ; Compara R0 e R1 e atualiza flags usadas por JEQ/JNE/JLE.
    CMP R0, R1
    ; Desvia para andaEsquerda quando o resultado da comparacao anterior indica igualdade.
    JEQ andaEsquerda
    ; Carrega em R1 tecla D; LOADN nao consulta a memoria nesse instante.
    LOADN R1, #'d'
    ; Compara R0 e R1 e atualiza flags usadas por JEQ/JNE/JLE.
    CMP R0, R1
    ; Desvia para andaDireita quando o resultado da comparacao anterior indica igualdade.
    JEQ andaDireita
    ; Salto incondicional para relogioInimigos; nao empilha endereco de retorno.
    JMP relogioInimigos

; ----------------------------------------------------------------
; ROTULO: andaCima
; FINALIDADE: Define direcao 0; deslocamento vertical de -40 no indice linear.
; ----------------------------------------------------------------
andaCima:
    ; Carrega em R0 valor imediato #0; LOADN nao consulta a memoria nesse instante.
    LOADN R0, #0
    ; Armazena o valor de R0 na variavel direcaoPacman.
    STORE direcaoPacman, R0
    ; Le a variavel de memoria posPacman e coloca seu conteudo em R1.
    LOAD R1, posPacman
    ; Subtrai R5 de R1, gravando em R1.
    SUB R1, R1, R5
    ; Salto incondicional para validaPassoPacman; nao empilha endereco de retorno.
    JMP validaPassoPacman
; ----------------------------------------------------------------
; ROTULO: andaDireita
; FINALIDADE: Define direcao 1; deslocamento horizontal de +1.
; ----------------------------------------------------------------
andaDireita:
    ; Carrega em R0 valor imediato #1; LOADN nao consulta a memoria nesse instante.
    LOADN R0, #1
    ; Armazena o valor de R0 na variavel direcaoPacman.
    STORE direcaoPacman, R0
    ; Le a variavel de memoria posPacman e coloca seu conteudo em R1.
    LOAD R1, posPacman
    ; Soma R1 + R4, salvando o resultado em R1.
    ADD R1, R1, R4
    ; Salto incondicional para validaPassoPacman; nao empilha endereco de retorno.
    JMP validaPassoPacman
; ----------------------------------------------------------------
; ROTULO: andaBaixo
; FINALIDADE: Define direcao 2; deslocamento vertical de +40.
; ----------------------------------------------------------------
andaBaixo:
    ; Carrega em R0 valor imediato #2; LOADN nao consulta a memoria nesse instante.
    LOADN R0, #2
    ; Armazena o valor de R0 na variavel direcaoPacman.
    STORE direcaoPacman, R0
    ; Le a variavel de memoria posPacman e coloca seu conteudo em R1.
    LOAD R1, posPacman
    ; Soma R1 + R5, salvando o resultado em R1.
    ADD R1, R1, R5
    ; Salto incondicional para validaPassoPacman; nao empilha endereco de retorno.
    JMP validaPassoPacman
; ----------------------------------------------------------------
; ROTULO: andaEsquerda
; FINALIDADE: Define direcao 3; deslocamento horizontal de -1.
; ----------------------------------------------------------------
andaEsquerda:
    ; Carrega em R0 valor imediato #3; LOADN nao consulta a memoria nesse instante.
    LOADN R0, #3
    ; Armazena o valor de R0 na variavel direcaoPacman.
    STORE direcaoPacman, R0
    ; Le a variavel de memoria posPacman e coloca seu conteudo em R1.
    LOAD R1, posPacman
    ; Subtrai R4 de R1, gravando em R1.
    SUB R1, R1, R4

; ----------------------------------------------------------------
; ROTULO: validaPassoPacman
; FINALIDADE: Primeira validacao do indice candidato para evitar leitura de memoria fora do intervalo.
; ----------------------------------------------------------------
validaPassoPacman:
    ; Nunca consulta memoria fora da tela
    ; Carrega em R2 valor imediato #1199; LOADN nao consulta a memoria nesse instante.
    LOADN R2, #1199
    ; Compara R1 e R2 e atualiza flags usadas por JEQ/JNE/JLE.
    CMP R1, R2
    ; Desvia para testaParedePacman quando o resultado da comparacao anterior indica menor ou igual.
    JLE testaParedePacman
    ; Salto incondicional para relogioInimigos; nao empilha endereco de retorno.
    JMP relogioInimigos

; ----------------------------------------------------------------
; ROTULO: testaParedePacman
; FINALIDADE: Consulta o mapa logico. Bloqueia #, verifica inimigos e trata consumo de ponto sem perder a informacao de colisao.
; ----------------------------------------------------------------
testaParedePacman:
    ; Copia conteudo de R6 para R7, preservando a origem.
    MOV R7, R6
    ; Soma R7 + R1, salvando o resultado em R7.
    ADD R7, R7, R1
    ; Le indiretamente memoria[R7] e copia o valor para R0.
    LOADI R0, R7
    ; Carrega em R2 simbolo logico de parede; LOADN nao consulta a memoria nesse instante.
    LOADN R2, #'#'
    ; Compara R0 e R2 e atualiza flags usadas por JEQ/JNE/JLE.
    CMP R0, R2
    ; Desvia para relogioInimigos quando o resultado da comparacao anterior indica igualdade.
    JEQ relogioInimigos
    ; Impede pisar em fantasma: a vida sera descontada no loop
    ; Chama a sub-rotina colisaoPosicaoPacman; endereco de retorno vai para a pilha.
    CALL colisaoPosicaoPacman
    ; Le a variavel de memoria flagDano e coloca seu conteudo em R0.
    LOAD R0, flagDano
    ; Carrega em R2 valor imediato #0; LOADN nao consulta a memoria nesse instante.
    LOADN R2, #0
    ; Compara R0 e R2 e atualiza flags usadas por JEQ/JNE/JLE.
    CMP R0, R2
    ; Desvia para trataDano quando o resultado da comparacao anterior indica diferenca.
    JNE trataDano
    ; Coleta bolinha e remove do mapa ANTES de desenhar jogador
    ; Copia conteudo de R6 para R7, preservando a origem.
    MOV R7, R6
    ; Soma R7 + R1, salvando o resultado em R7.
    ADD R7, R7, R1
    ; Le indiretamente memoria[R7] e copia o valor para R0.
    LOADI R0, R7
    ; Carrega em R2 valor imediato #46; LOADN nao consulta a memoria nesse instante.
    LOADN R2, #46
    ; Compara R0 e R2 e atualiza flags usadas por JEQ/JNE/JLE.
    CMP R0, R2
    ; Desvia para movePacmanVisual quando o resultado da comparacao anterior indica diferenca.
    JNE movePacmanVisual
    ; Carrega em R0 tecla Espaco; LOADN nao consulta a memoria nesse instante.
    LOADN R0, #' '
    ; Escreve R0 na memoria apontada por R7; acesso indireto.
    STOREI R7, R0
    ; Le a variavel de memoria pontos e coloca seu conteudo em R0.
    LOAD R0, pontos
    ; Incrementa R0 em uma unidade; frequente nos contadores e nos movimentos horizontais.
    INC R0
    ; Armazena o valor de R0 na variavel pontos.
    STORE pontos, R0
    ; Le a variavel de memoria restantes e coloca seu conteudo em R0.
    LOAD R0, restantes
    ; Decrementa R0 em uma unidade; utilizado em contadores, vidas ou deslocamento para esquerda.
    DEC R0
    ; Armazena o valor de R0 na variavel restantes.
    STORE restantes, R0
    ; Chama a sub-rotina desenhaHUD; endereco de retorno vai para a pilha.
    CALL desenhaHUD

; ----------------------------------------------------------------
; ROTULO: movePacmanVisual
; FINALIDADE: Restaura a posicao anterior, grava a nova, alterna o sprite, desenha e verifica se houve vitoria.
; ----------------------------------------------------------------
movePacmanVisual:
    ; Empilha R1 para preservar seu valor durante esta rotina.
    PUSH R1
    ; Le a variavel de memoria posPacman e coloca seu conteudo em R1.
    LOAD R1, posPacman
    ; Chama a sub-rotina restauraCelula; endereco de retorno vai para a pilha.
    CALL restauraCelula
    ; Recupera R1 da pilha, na ordem inversa dos PUSH.
    POP R1
    ; Armazena o valor de R1 na variavel posPacman.
    STORE posPacman, R1
    ; Chama a sub-rotina alternaSpritePacman; endereco de retorno vai para a pilha.
    CALL alternaSpritePacman
    ; Chama a sub-rotina desenhaPacman; endereco de retorno vai para a pilha.
    CALL desenhaPacman
    ; Carrega em R0 valor imediato #700; LOADN nao consulta a memoria nesse instante.
    LOADN R0, #700
    ; Armazena o valor de R0 na variavel contadorPacman.
    STORE contadorPacman, R0
    ; Le a variavel de memoria restantes e coloca seu conteudo em R0.
    LOAD R0, restantes
    ; Carrega em R2 valor imediato #0; LOADN nao consulta a memoria nesse instante.
    LOADN R2, #0
    ; Compara R0 e R2 e atualiza flags usadas por JEQ/JNE/JLE.
    CMP R0, R2
    ; Desvia para telaVitoria quando o resultado da comparacao anterior indica igualdade.
    JEQ telaVitoria
    ; Salto incondicional para relogioInimigos; nao empilha endereco de retorno.
    JMP relogioInimigos

; Relogio em duas etapas. Os valores 2000 e 50 abaixo refletem
; a velocidade ajustada pela usuaria: preserve para manter o ritmo.
; Nao usa espera bloqueante: o teclado continua sendo lido.
; ----------------------------------------------------------------
; ROTULO: relogioInimigos
; FINALIDADE: Temporizacao de dois niveis (2000 x 50), permitindo manter o teclado responsivo enquanto os fantasmas se movem mais lentamente.
; ----------------------------------------------------------------
relogioInimigos:
    ; Le a variavel de memoria contadorFantasma e coloca seu conteudo em R0.
    LOAD R0, contadorFantasma
    ; Incrementa R0 em uma unidade; frequente nos contadores e nos movimentos horizontais.
    INC R0
    ; Carrega em R1 limite do contador rapido de fantasmas; LOADN nao consulta a memoria nesse instante.
    LOADN R1, #2000
    ; Compara R0 e R1 e atualiza flags usadas por JEQ/JNE/JLE.
    CMP R0, R1
    ; Desvia para salvaRelogio quando o resultado da comparacao anterior indica diferenca.
    JNE salvaRelogio

    ; Um bloco do contador rapido terminou.
    ; Carrega em R0 valor imediato #0; LOADN nao consulta a memoria nesse instante.
    LOADN R0, #0
    ; Armazena o valor de R0 na variavel contadorFantasma.
    STORE contadorFantasma, R0
    ; Le a variavel de memoria contadorFantasmaLento e coloca seu conteudo em R0.
    LOAD R0, contadorFantasmaLento
    ; Incrementa R0 em uma unidade; frequente nos contadores e nos movimentos horizontais.
    INC R0
    ; Carrega em R1 limite do contador lento de fantasmas; LOADN nao consulta a memoria nesse instante.
    LOADN R1, #50
    ; Compara R0 e R1 e atualiza flags usadas por JEQ/JNE/JLE.
    CMP R0, R1
    ; Desvia para salvaRelogioLento quando o resultado da comparacao anterior indica diferenca.
    JNE salvaRelogioLento

    ; Limite do contador lento atingido: move os quatro fantasmas.
    ; Carrega em R0 valor imediato #0; LOADN nao consulta a memoria nesse instante.
    LOADN R0, #0
    ; Armazena o valor de R0 na variavel contadorFantasmaLento.
    STORE contadorFantasmaLento, R0
    ; Chama a sub-rotina movimentaTodosFantasmas; endereco de retorno vai para a pilha.
    CALL movimentaTodosFantasmas
    ; Le a variavel de memoria flagDano e coloca seu conteudo em R0.
    LOAD R0, flagDano
    ; Carrega em R1 valor imediato #0; LOADN nao consulta a memoria nesse instante.
    LOADN R1, #0
    ; Compara R0 e R1 e atualiza flags usadas por JEQ/JNE/JLE.
    CMP R0, R1
    ; Desvia para trataDano quando o resultado da comparacao anterior indica diferenca.
    JNE trataDano
    ; Salto incondicional para loopJogo; nao empilha endereco de retorno.
    JMP loopJogo

; ----------------------------------------------------------------
; ROTULO: salvaRelogioLento
; FINALIDADE: Persiste o contador lento e devolve o controle ao laco.
; ----------------------------------------------------------------
salvaRelogioLento:
    ; Armazena o valor de R0 na variavel contadorFantasmaLento.
    STORE contadorFantasmaLento, R0
    ; Salto incondicional para loopJogo; nao empilha endereco de retorno.
    JMP loopJogo

; ----------------------------------------------------------------
; ROTULO: salvaRelogio
; FINALIDADE: Persiste o contador rapido e devolve o controle ao laco.
; ----------------------------------------------------------------
salvaRelogio:
    ; Armazena o valor de R0 na variavel contadorFantasma.
    STORE contadorFantasma, R0
    ; Salto incondicional para loopJogo; nao empilha endereco de retorno.
    JMP loopJogo

; ----------------------------------------------------------------
; ROTULO: cicloPausado
; FINALIDADE: Enquanto estadoJogo e diferente de zero, ignora movimento, mas continua a verificar teclas de controle.
; ----------------------------------------------------------------
cicloPausado:
    ; Salto incondicional para loopJogo; nao empilha endereco de retorno.
    JMP loopJogo

; ----------------------------------------------------------------
; ROTULO: alternaPausa
; FINALIDADE: Decide entre ativar e desativar a pausa com base no estado guardado.
; ----------------------------------------------------------------
alternaPausa:
    ; Le a variavel de memoria estadoJogo e coloca seu conteudo em R0.
    LOAD R0, estadoJogo
    ; Carrega em R1 valor imediato #0; LOADN nao consulta a memoria nesse instante.
    LOADN R1, #0
    ; Compara R0 e R1 e atualiza flags usadas por JEQ/JNE/JLE.
    CMP R0, R1
    ; Desvia para iniciaPausa quando o resultado da comparacao anterior indica igualdade.
    JEQ iniciaPausa
    ; Carrega em R1 valor imediato #1; LOADN nao consulta a memoria nesse instante.
    LOADN R1, #1
    ; Compara R0 e R1 e atualiza flags usadas por JEQ/JNE/JLE.
    CMP R0, R1
    ; Desvia para terminaPausa quando o resultado da comparacao anterior indica igualdade.
    JEQ terminaPausa
    ; Salto incondicional para loopJogo; nao empilha endereco de retorno.
    JMP loopJogo
; ----------------------------------------------------------------
; ROTULO: iniciaPausa
; FINALIDADE: Marca o jogo como pausado e escreve uma mensagem temporaria na parte inferior.
; ----------------------------------------------------------------
iniciaPausa:
    ; Carrega em R0 valor imediato #1; LOADN nao consulta a memoria nesse instante.
    LOADN R0, #1
    ; Armazena o valor de R0 na variavel estadoJogo.
    STORE estadoJogo, R0
    ; Carrega em R0 endereco de memoria do simbolo textoPausa; LOADN nao consulta a memoria nesse instante.
    LOADN R0, #textoPausa
    ; Carrega em R1 valor imediato #1084; LOADN nao consulta a memoria nesse instante.
    LOADN R1, #1084
    ; Chama a sub-rotina imprimeTexto; endereco de retorno vai para a pilha.
    CALL imprimeTexto
    ; Salto incondicional para loopJogo; nao empilha endereco de retorno.
    JMP loopJogo
; ----------------------------------------------------------------
; ROTULO: terminaPausa
; FINALIDADE: Remove a pausa e limpa o texto de mensagem.
; ----------------------------------------------------------------
terminaPausa:
    ; Carrega em R0 valor imediato #0; LOADN nao consulta a memoria nesse instante.
    LOADN R0, #0
    ; Armazena o valor de R0 na variavel estadoJogo.
    STORE estadoJogo, R0
    ; Chama a sub-rotina limpaMensagem; endereco de retorno vai para a pilha.
    CALL limpaMensagem
    ; Salto incondicional para loopJogo; nao empilha endereco de retorno.
    JMP loopJogo

; ================================================================
; VIDAS, RESPAWN E TELAS FINAIS
; ================================================================
; ----------------------------------------------------------------
; ROTULO: trataDano
; FINALIDADE: Consome uma vida. Se zerar, exibe derrota; senao restaura o mapa e reinicializa a posicao dos personagens.
; ----------------------------------------------------------------
trataDano:
    ; Carrega em R0 valor imediato #0; LOADN nao consulta a memoria nesse instante.
    LOADN R0, #0
    ; Armazena o valor de R0 na variavel flagDano.
    STORE flagDano, R0
    ; Le a variavel de memoria vidas e coloca seu conteudo em R0.
    LOAD R0, vidas
    ; Decrementa R0 em uma unidade; utilizado em contadores, vidas ou deslocamento para esquerda.
    DEC R0
    ; Armazena o valor de R0 na variavel vidas.
    STORE vidas, R0
    ; Chama a sub-rotina desenhaHUD; endereco de retorno vai para a pilha.
    CALL desenhaHUD
    ; Carrega em R1 valor imediato #0; LOADN nao consulta a memoria nesse instante.
    LOADN R1, #0
    ; Compara R0 e R1 e atualiza flags usadas por JEQ/JNE/JLE.
    CMP R0, R1
    ; Desvia para telaDerrota quando o resultado da comparacao anterior indica igualdade.
    JEQ telaDerrota
    ; Remove personagens sobrepostos, restaura fundo do mapa
    ; Chama a sub-rotina apagaTodosFantasmas; endereco de retorno vai para a pilha.
    CALL apagaTodosFantasmas
    ; Le a variavel de memoria posPacman e coloca seu conteudo em R1.
    LOAD R1, posPacman
    ; Chama a sub-rotina restauraCelula; endereco de retorno vai para a pilha.
    CALL restauraCelula
    ; Reposiciona Pac-Man e os quatro fantasmas
    ; Carrega em R0 valor imediato #780; LOADN nao consulta a memoria nesse instante.
    LOADN R0, #780
    ; Armazena o valor de R0 na variavel posPacman.
    STORE posPacman, R0
    ; Chama a sub-rotina iniciaFantasmas; endereco de retorno vai para a pilha.
    CALL iniciaFantasmas
    ; Chama a sub-rotina desenhaPacman; endereco de retorno vai para a pilha.
    CALL desenhaPacman
    ; Chama a sub-rotina desenhaTodosFantasmas; endereco de retorno vai para a pilha.
    CALL desenhaTodosFantasmas
    ; Carrega em R0 valor imediato #0; LOADN nao consulta a memoria nesse instante.
    LOADN R0, #0
    ; Armazena o valor de R0 na variavel contadorFantasma.
    STORE contadorFantasma, R0
    ; Armazena o valor de R0 na variavel contadorPacman.
    STORE contadorPacman, R0
    ; Salto incondicional para loopJogo; nao empilha endereco de retorno.
    JMP loopJogo

; ----------------------------------------------------------------
; ROTULO: telaVitoria
; FINALIDADE: Chama a tela visual de vitoria exportada, depois entra na espera por R ou Q.
; ----------------------------------------------------------------
telaVitoria:
    ; Limpa o labirinto e mostra a tela personalizada.
    ; Chama a sub-rotina limpaTelaVisual; endereco de retorno vai para a pilha.
    CALL limpaTelaVisual
    ; Chama a sub-rotina imprimeTelaVitoriaPersonalizada; endereco de retorno vai para a pilha.
    CALL imprimeTelaVitoriaPersonalizada
    ; Salto incondicional para esperaFim; nao empilha endereco de retorno.
    JMP esperaFim

; ----------------------------------------------------------------
; ROTULO: telaDerrota
; FINALIDADE: Chama a tela visual de Game Over exportada, depois entra na espera por R ou Q.
; ----------------------------------------------------------------
telaDerrota:
    ; Limpa o labirinto e mostra a tela personalizada.
    ; Chama a sub-rotina limpaTelaVisual; endereco de retorno vai para a pilha.
    CALL limpaTelaVisual
    ; Chama a sub-rotina imprimeTelaGameOverPersonalizada; endereco de retorno vai para a pilha.
    CALL imprimeTelaGameOverPersonalizada
    ; Salto incondicional para esperaFim; nao empilha endereco de retorno.
    JMP esperaFim

; ----------------------------------------------------------------
; ROTULO: esperaFim
; FINALIDADE: Laco das telas finais: r retorna ao inicio e q encerra a execucao.
; ----------------------------------------------------------------
esperaFim:
    ; Le entrada do teclado para R0; sem tecla disponivel, a rotina segue sem bloquear.
    INCHAR R0
    ; Carrega em R1 tecla R; LOADN nao consulta a memoria nesse instante.
    LOADN R1, #'r'
    ; Compara R0 e R1 e atualiza flags usadas por JEQ/JNE/JLE.
    CMP R0, R1
    ; Desvia para inicio quando o resultado da comparacao anterior indica igualdade.
    JEQ inicio
    ; Carrega em R1 tecla Q; LOADN nao consulta a memoria nesse instante.
    LOADN R1, #'q'
    ; Compara R0 e R1 e atualiza flags usadas por JEQ/JNE/JLE.
    CMP R0, R1
    ; Desvia para encerrarJogo quando o resultado da comparacao anterior indica igualdade.
    JEQ encerrarJogo
    ; Salto incondicional para esperaFim; nao empilha endereco de retorno.
    JMP esperaFim

; ----------------------------------------------------------------
; ROTULO: encerrarJogo
; FINALIDADE: Executa HALT, instruindo o processador a parar.
; ----------------------------------------------------------------
encerrarJogo:
    ; Interrompe a execucao do processador simulado.
    HALT

; ================================================================
; HUD / TEXTO
; ================================================================
; ----------------------------------------------------------------
; ROTULO: desenhaHUD
; FINALIDADE: Desenha nome, pontos, vidas, pontos restantes e controles do jogo. Salva e recupera registradores usados.
; ----------------------------------------------------------------
desenhaHUD:
    ; Empilha R0 para preservar seu valor durante esta rotina.
    PUSH R0
    ; Empilha R1 para preservar seu valor durante esta rotina.
    PUSH R1
    ; Empilha R2 para preservar seu valor durante esta rotina.
    PUSH R2
    ; Empilha R3 para preservar seu valor durante esta rotina.
    PUSH R3
    ; Empilha R4 para preservar seu valor durante esta rotina.
    PUSH R4
    ; Empilha R7 para preservar seu valor durante esta rotina.
    PUSH R7
    ; Carrega em R0 endereco de memoria do simbolo textoTitulo; LOADN nao consulta a memoria nesse instante.
    LOADN R0, #textoTitulo
    ; Carrega em R1 valor imediato #1; LOADN nao consulta a memoria nesse instante.
    LOADN R1, #1
    ; Chama a sub-rotina imprimeTexto; endereco de retorno vai para a pilha.
    CALL imprimeTexto
    ; Carrega em R0 endereco de memoria do simbolo textoScore; LOADN nao consulta a memoria nesse instante.
    LOADN R0, #textoScore
    ; Carrega em R1 valor imediato #42; LOADN nao consulta a memoria nesse instante.
    LOADN R1, #42
    ; Chama a sub-rotina imprimeTexto; endereco de retorno vai para a pilha.
    CALL imprimeTexto
    ; Carrega em R0 endereco de memoria do simbolo textoVidas; LOADN nao consulta a memoria nesse instante.
    LOADN R0, #textoVidas
    ; Carrega em R1 valor imediato #62; LOADN nao consulta a memoria nesse instante.
    LOADN R1, #62
    ; Chama a sub-rotina imprimeTexto; endereco de retorno vai para a pilha.
    CALL imprimeTexto
    ; Carrega em R0 endereco de memoria do simbolo textoRest; LOADN nao consulta a memoria nesse instante.
    LOADN R0, #textoRest
    ; Carrega em R1 valor imediato #82; LOADN nao consulta a memoria nesse instante.
    LOADN R1, #82
    ; Chama a sub-rotina imprimeTexto; endereco de retorno vai para a pilha.
    CALL imprimeTexto
    ; Placar tres digitos e numero de vidas
    ; Le a variavel de memoria pontos e coloca seu conteudo em R0.
    LOAD R0, pontos
    ; Carrega em R1 valor imediato #49; LOADN nao consulta a memoria nesse instante.
    LOADN R1, #49
    ; Chama a sub-rotina desenhaTresDigitos; endereco de retorno vai para a pilha.
    CALL desenhaTresDigitos
    ; Le a variavel de memoria vidas e coloca seu conteudo em R0.
    LOAD R0, vidas
    ; Carrega em R1 valor imediato #69; LOADN nao consulta a memoria nesse instante.
    LOADN R1, #69
    ; Chama a sub-rotina desenhaTresDigitos; endereco de retorno vai para a pilha.
    CALL desenhaTresDigitos
    ; Le a variavel de memoria restantes e coloca seu conteudo em R0.
    LOAD R0, restantes
    ; Carrega em R1 valor imediato #88; LOADN nao consulta a memoria nesse instante.
    LOADN R1, #88
    ; Chama a sub-rotina desenhaTresDigitos; endereco de retorno vai para a pilha.
    CALL desenhaTresDigitos
    ; Carrega em R0 endereco de memoria do simbolo textoAjuda; LOADN nao consulta a memoria nesse instante.
    LOADN R0, #textoAjuda
    ; Carrega em R1 valor imediato #1121; LOADN nao consulta a memoria nesse instante.
    LOADN R1, #1121
    ; Chama a sub-rotina imprimeTexto; endereco de retorno vai para a pilha.
    CALL imprimeTexto
    ; Recupera R7 da pilha, na ordem inversa dos PUSH.
    POP R7
    ; Recupera R4 da pilha, na ordem inversa dos PUSH.
    POP R4
    ; Recupera R3 da pilha, na ordem inversa dos PUSH.
    POP R3
    ; Recupera R2 da pilha, na ordem inversa dos PUSH.
    POP R2
    ; Recupera R1 da pilha, na ordem inversa dos PUSH.
    POP R1
    ; Recupera R0 da pilha, na ordem inversa dos PUSH.
    POP R0
    ; Retorna a sub-rotina chamadora usando o endereco salvo na pilha.
    RTS

; R0 valor (0..999); R1 primeira coluna
; ----------------------------------------------------------------
; ROTULO: desenhaTresDigitos
; FINALIDADE: Converte numero nao negativo em tres digitos decimais por subtracoes sucessivas de 100 e 10.
; ----------------------------------------------------------------
desenhaTresDigitos:
    ; Empilha R0 para preservar seu valor durante esta rotina.
    PUSH R0
    ; Empilha R1 para preservar seu valor durante esta rotina.
    PUSH R1
    ; Empilha R2 para preservar seu valor durante esta rotina.
    PUSH R2
    ; Empilha R3 para preservar seu valor durante esta rotina.
    PUSH R3
    ; Empilha R4 para preservar seu valor durante esta rotina.
    PUSH R4
    ; Carrega em R2 valor imediato #0; LOADN nao consulta a memoria nesse instante.
    LOADN R2, #0
    ; Carrega em R3 valor imediato #0; LOADN nao consulta a memoria nesse instante.
    LOADN R3, #0
; ----------------------------------------------------------------
; ROTULO: contaCentHUD
; FINALIDADE: Calcula centena diminuindo 100 ate o resto ficar menor que 100.
; ----------------------------------------------------------------
contaCentHUD:
    ; Carrega em R4 valor imediato #99; LOADN nao consulta a memoria nesse instante.
    LOADN R4, #99
    ; Compara R0 e R4 e atualiza flags usadas por JEQ/JNE/JLE.
    CMP R0, R4
    ; Desvia para contaDezHUD quando o resultado da comparacao anterior indica menor ou igual.
    JLE contaDezHUD
    ; Carrega em R4 valor imediato #100; LOADN nao consulta a memoria nesse instante.
    LOADN R4, #100
    ; Subtrai R4 de R0, gravando em R0.
    SUB R0, R0, R4
    ; Incrementa R2 em uma unidade; frequente nos contadores e nos movimentos horizontais.
    INC R2
    ; Salto incondicional para contaCentHUD; nao empilha endereco de retorno.
    JMP contaCentHUD
; ----------------------------------------------------------------
; ROTULO: contaDezHUD
; FINALIDADE: Calcula dezena diminuindo 10 ate o resto ficar menor que 10.
; ----------------------------------------------------------------
contaDezHUD:
    ; Carrega em R4 valor imediato #9; LOADN nao consulta a memoria nesse instante.
    LOADN R4, #9
    ; Compara R0 e R4 e atualiza flags usadas por JEQ/JNE/JLE.
    CMP R0, R4
    ; Desvia para escreveHUD quando o resultado da comparacao anterior indica menor ou igual.
    JLE escreveHUD
    ; Carrega em R4 valor imediato #10; LOADN nao consulta a memoria nesse instante.
    LOADN R4, #10
    ; Subtrai R4 de R0, gravando em R0.
    SUB R0, R0, R4
    ; Incrementa R3 em uma unidade; frequente nos contadores e nos movimentos horizontais.
    INC R3
    ; Salto incondicional para contaDezHUD; nao empilha endereco de retorno.
    JMP contaDezHUD
; ----------------------------------------------------------------
; ROTULO: escreveHUD
; FINALIDADE: Soma 48 aos valores de 0 a 9 para obter caracteres ASCII e exibe tres digitos por OUTCHAR.
; ----------------------------------------------------------------
escreveHUD:
    ; Empilha R0 para preservar seu valor durante esta rotina.
    PUSH R0
    ; Carrega em R4 valor imediato #48; LOADN nao consulta a memoria nesse instante.
    LOADN R4, #48
    ; Soma R2 + R4, salvando o resultado em R2.
    ADD R2, R2, R4
    ; Exibe o caractere/cor codificado em R2 na posicao linear de video indicada por R1.
    OUTCHAR R2, R1
    ; Incrementa R1 em uma unidade; frequente nos contadores e nos movimentos horizontais.
    INC R1
    ; Soma R3 + R4, salvando o resultado em R3.
    ADD R3, R3, R4
    ; Exibe o caractere/cor codificado em R3 na posicao linear de video indicada por R1.
    OUTCHAR R3, R1
    ; Incrementa R1 em uma unidade; frequente nos contadores e nos movimentos horizontais.
    INC R1
    ; Recupera R0 da pilha, na ordem inversa dos PUSH.
    POP R0
    ; Soma R0 + R4, salvando o resultado em R0.
    ADD R0, R0, R4
    ; Exibe o caractere/cor codificado em R0 na posicao linear de video indicada por R1.
    OUTCHAR R0, R1
    ; Recupera R4 da pilha, na ordem inversa dos PUSH.
    POP R4
    ; Recupera R3 da pilha, na ordem inversa dos PUSH.
    POP R3
    ; Recupera R2 da pilha, na ordem inversa dos PUSH.
    POP R2
    ; Recupera R1 da pilha, na ordem inversa dos PUSH.
    POP R1
    ; Recupera R0 da pilha, na ordem inversa dos PUSH.
    POP R0
    ; Retorna a sub-rotina chamadora usando o endereco salvo na pilha.
    RTS

; R0 endereco do texto, R1 posicao da tela
; ----------------------------------------------------------------
; ROTULO: imprimeTexto
; FINALIDADE: Sub-rotina de texto: recebe endereco inicial em R0 e posicao de tela em R1.
; ----------------------------------------------------------------
imprimeTexto:
    ; Empilha R0 para preservar seu valor durante esta rotina.
    PUSH R0
    ; Empilha R1 para preservar seu valor durante esta rotina.
    PUSH R1
    ; Empilha R2 para preservar seu valor durante esta rotina.
    PUSH R2
    ; Empilha R7 para preservar seu valor durante esta rotina.
    PUSH R7
    ; Copia conteudo de R0 para R7, preservando a origem.
    MOV R7, R0
; ----------------------------------------------------------------
; ROTULO: imprimeTextoLoop
; FINALIDADE: Percorre caracteres na memoria ate terminador 0 e escreve um por vez na tela.
; ----------------------------------------------------------------
imprimeTextoLoop:
    ; Le indiretamente memoria[R7] e copia o valor para R2.
    LOADI R2, R7
    ; Carrega em R0 valor imediato #0; LOADN nao consulta a memoria nesse instante.
    LOADN R0, #0
    ; Compara R2 e R0 e atualiza flags usadas por JEQ/JNE/JLE.
    CMP R2, R0
    ; Desvia para terminaImprimeTexto quando o resultado da comparacao anterior indica igualdade.
    JEQ terminaImprimeTexto
    ; Exibe o caractere/cor codificado em R2 na posicao linear de video indicada por R1.
    OUTCHAR R2, R1
    ; Incrementa R7 em uma unidade; frequente nos contadores e nos movimentos horizontais.
    INC R7
    ; Incrementa R1 em uma unidade; frequente nos contadores e nos movimentos horizontais.
    INC R1
    ; Salto incondicional para imprimeTextoLoop; nao empilha endereco de retorno.
    JMP imprimeTextoLoop
; ----------------------------------------------------------------
; ROTULO: terminaImprimeTexto
; FINALIDADE: Desempilha os registradores modificados por imprimeTexto e retorna.
; ----------------------------------------------------------------
terminaImprimeTexto:
    ; Recupera R7 da pilha, na ordem inversa dos PUSH.
    POP R7
    ; Recupera R2 da pilha, na ordem inversa dos PUSH.
    POP R2
    ; Recupera R1 da pilha, na ordem inversa dos PUSH.
    POP R1
    ; Recupera R0 da pilha, na ordem inversa dos PUSH.
    POP R0
    ; Retorna a sub-rotina chamadora usando o endereco salvo na pilha.
    RTS

; ----------------------------------------------------------------
; ROTULO: limpaTelaVisual
; FINALIDADE: Limpa todas as 1200 posicoes na saida de video, sem mexer nas celulas logicas do mapa.
; ----------------------------------------------------------------
limpaTelaVisual:
    ; Empilha R0 para preservar seu valor durante esta rotina.
    PUSH R0
    ; Empilha R1 para preservar seu valor durante esta rotina.
    PUSH R1
    ; Empilha R2 para preservar seu valor durante esta rotina.
    PUSH R2
    ; Carrega em R0 tecla Espaco; LOADN nao consulta a memoria nesse instante.
    LOADN R0, #' '
    ; Carrega em R1 valor imediato #0; LOADN nao consulta a memoria nesse instante.
    LOADN R1, #0
    ; Carrega em R2 total de celulas (40x30); LOADN nao consulta a memoria nesse instante.
    LOADN R2, #1200
; ----------------------------------------------------------------
; ROTULO: limpaTelaLoop
; FINALIDADE: Escreve espaco nas posicoes 0 ate 1199.
; ----------------------------------------------------------------
limpaTelaLoop:
    ; Compara R1 e R2 e atualiza flags usadas por JEQ/JNE/JLE.
    CMP R1, R2
    ; Desvia para terminaLimpaTela quando o resultado da comparacao anterior indica igualdade.
    JEQ terminaLimpaTela
    ; Exibe o caractere/cor codificado em R0 na posicao linear de video indicada por R1.
    OUTCHAR R0, R1
    ; Incrementa R1 em uma unidade; frequente nos contadores e nos movimentos horizontais.
    INC R1
    ; Salto incondicional para limpaTelaLoop; nao empilha endereco de retorno.
    JMP limpaTelaLoop
; ----------------------------------------------------------------
; ROTULO: terminaLimpaTela
; FINALIDADE: Restaura registradores e retorna da limpeza de tela.
; ----------------------------------------------------------------
terminaLimpaTela:
    ; Recupera R2 da pilha, na ordem inversa dos PUSH.
    POP R2
    ; Recupera R1 da pilha, na ordem inversa dos PUSH.
    POP R1
    ; Recupera R0 da pilha, na ordem inversa dos PUSH.
    POP R0
    ; Retorna a sub-rotina chamadora usando o endereco salvo na pilha.
    RTS

; ----------------------------------------------------------------
; ROTULO: limpaMensagem
; FINALIDADE: Apaga somente a faixa inferior usada pela mensagem de pausa.
; ----------------------------------------------------------------
limpaMensagem:
    ; Empilha R0 para preservar seu valor durante esta rotina.
    PUSH R0
    ; Empilha R1 para preservar seu valor durante esta rotina.
    PUSH R1
    ; Empilha R2 para preservar seu valor durante esta rotina.
    PUSH R2
    ; Carrega em R0 tecla Espaco; LOADN nao consulta a memoria nesse instante.
    LOADN R0, #' '
    ; Carrega em R1 valor imediato #1080; LOADN nao consulta a memoria nesse instante.
    LOADN R1, #1080
    ; Carrega em R2 valor imediato #1120; LOADN nao consulta a memoria nesse instante.
    LOADN R2, #1120
; ----------------------------------------------------------------
; ROTULO: limpaMensagemLoop
; FINALIDADE: Escreve espacos entre as posicoes 1080 e 1119.
; ----------------------------------------------------------------
limpaMensagemLoop:
    ; Compara R1 e R2 e atualiza flags usadas por JEQ/JNE/JLE.
    CMP R1, R2
    ; Desvia para terminaLimpaMensagem quando o resultado da comparacao anterior indica igualdade.
    JEQ terminaLimpaMensagem
    ; Exibe o caractere/cor codificado em R0 na posicao linear de video indicada por R1.
    OUTCHAR R0, R1
    ; Incrementa R1 em uma unidade; frequente nos contadores e nos movimentos horizontais.
    INC R1
    ; Salto incondicional para limpaMensagemLoop; nao empilha endereco de retorno.
    JMP limpaMensagemLoop
; ----------------------------------------------------------------
; ROTULO: terminaLimpaMensagem
; FINALIDADE: Restitui registradores e retorna.
; ----------------------------------------------------------------
terminaLimpaMensagem:
    ; Recupera R2 da pilha, na ordem inversa dos PUSH.
    POP R2
    ; Recupera R1 da pilha, na ordem inversa dos PUSH.
    POP R1
    ; Recupera R0 da pilha, na ordem inversa dos PUSH.
    POP R0
    ; Retorna a sub-rotina chamadora usando o endereco salvo na pilha.
    RTS

; ----------------------------------------------------------------
; ROTULO: contaBolinhas
; FINALIDADE: Varre o intervalo interno do labirinto e totaliza as celulas contendo ponto.
; ----------------------------------------------------------------
contaBolinhas:
    ; Empilha R0 para preservar seu valor durante esta rotina.
    PUSH R0
    ; Empilha R1 para preservar seu valor durante esta rotina.
    PUSH R1
    ; Empilha R2 para preservar seu valor durante esta rotina.
    PUSH R2
    ; Empilha R7 para preservar seu valor durante esta rotina.
    PUSH R7
    ; Carrega em R0 valor imediato #0; LOADN nao consulta a memoria nesse instante.
    LOADN R0, #0
    ; Armazena o valor de R0 na variavel restantes.
    STORE restantes, R0
    ; Carrega em R1 valor imediato #240; LOADN nao consulta a memoria nesse instante.
    LOADN R1, #240
    ; Carrega em R2 valor imediato #960; LOADN nao consulta a memoria nesse instante.
    LOADN R2, #960
; ----------------------------------------------------------------
; ROTULO: loopContagem
; FINALIDADE: Le cada caractere do mapa e compara com ponto ASCII.
; ----------------------------------------------------------------
loopContagem:
    ; Compara R1 e R2 e atualiza flags usadas por JEQ/JNE/JLE.
    CMP R1, R2
    ; Desvia para fimContagem quando o resultado da comparacao anterior indica igualdade.
    JEQ fimContagem
    ; Copia conteudo de R6 para R7, preservando a origem.
    MOV R7, R6
    ; Soma R7 + R1, salvando o resultado em R7.
    ADD R7, R7, R1
    ; Le indiretamente memoria[R7] e copia o valor para R0.
    LOADI R0, R7
    ; Carrega em R7 simbolo de ponto/bolinha; LOADN nao consulta a memoria nesse instante.
    LOADN R7, #'.'
    ; Compara R0 e R7 e atualiza flags usadas por JEQ/JNE/JLE.
    CMP R0, R7
    ; Desvia para proximoNaContagem quando o resultado da comparacao anterior indica diferenca.
    JNE proximoNaContagem
    ; Le a variavel de memoria restantes e coloca seu conteudo em R0.
    LOAD R0, restantes
    ; Incrementa R0 em uma unidade; frequente nos contadores e nos movimentos horizontais.
    INC R0
    ; Armazena o valor de R0 na variavel restantes.
    STORE restantes, R0
; ----------------------------------------------------------------
; ROTULO: proximoNaContagem
; FINALIDADE: Avanca ao proximo indice da memoria do mapa.
; ----------------------------------------------------------------
proximoNaContagem:
    ; Incrementa R1 em uma unidade; frequente nos contadores e nos movimentos horizontais.
    INC R1
    ; Salto incondicional para loopContagem; nao empilha endereco de retorno.
    JMP loopContagem
; ----------------------------------------------------------------
; ROTULO: fimContagem
; FINALIDADE: Restaura registradores salvos e retorna quantidade em restantes.
; ----------------------------------------------------------------
fimContagem:
    ; Recupera R7 da pilha, na ordem inversa dos PUSH.
    POP R7
    ; Recupera R2 da pilha, na ordem inversa dos PUSH.
    POP R2
    ; Recupera R1 da pilha, na ordem inversa dos PUSH.
    POP R1
    ; Recupera R0 da pilha, na ordem inversa dos PUSH.
    POP R0
    ; Retorna a sub-rotina chamadora usando o endereco salvo na pilha.
    RTS

; R1 posicao que precisa restaurar; preserva R1
; ----------------------------------------------------------------
; ROTULO: restauraCelula
; FINALIDADE: Redesenha na tela o caractere logico guardado no mapa, removendo temporariamente o sprite que estava sobre a celula.
; ----------------------------------------------------------------
restauraCelula:
    ; Empilha R0 para preservar seu valor durante esta rotina.
    PUSH R0
    ; Empilha R7 para preservar seu valor durante esta rotina.
    PUSH R7
    ; Copia conteudo de R6 para R7, preservando a origem.
    MOV R7, R6
    ; Soma R7 + R1, salvando o resultado em R7.
    ADD R7, R7, R1
    ; Le indiretamente memoria[R7] e copia o valor para R0.
    LOADI R0, R7
    ; Exibe o caractere/cor codificado em R0 na posicao linear de video indicada por R1.
    OUTCHAR R0, R1
    ; Recupera R7 da pilha, na ordem inversa dos PUSH.
    POP R7
    ; Recupera R0 da pilha, na ordem inversa dos PUSH.
    POP R0
    ; Retorna a sub-rotina chamadora usando o endereco salvo na pilha.
    RTS

; Sprite 1 = boca aberta, sprite 2 = boca quase fechada.
; A cor amarela e aplicada somente na renderizacao (11 * 256).
; O mapa continua armazenando apenas paredes, pontos e espacos.
; ----------------------------------------------------------------
; ROTULO: desenhaPacman
; FINALIDADE: Combina o indice de sprite 1 ou 2 com a cor amarela 11*256 e escreve na posicao atual.
; ----------------------------------------------------------------
desenhaPacman:
    ; Empilha R0 para preservar seu valor durante esta rotina.
    PUSH R0
    ; Empilha R1 para preservar seu valor durante esta rotina.
    PUSH R1
    ; Empilha R7 para preservar seu valor durante esta rotina.
    PUSH R7
    ; Le a variavel de memoria posPacman e coloca seu conteudo em R1.
    LOAD R1, posPacman
    ; Le a variavel de memoria spritePacman e coloca seu conteudo em R0.
    LOAD R0, spritePacman
    ; Carrega em R7 cor amarela 11 deslocada em 256; LOADN nao consulta a memoria nesse instante.
    LOADN R7, #2816
    ; Soma R0 + R7, salvando o resultado em R0.
    ADD R0, R0, R7
    ; Exibe o caractere/cor codificado em R0 na posicao linear de video indicada por R1.
    OUTCHAR R0, R1
    ; Recupera R7 da pilha, na ordem inversa dos PUSH.
    POP R7
    ; Recupera R1 da pilha, na ordem inversa dos PUSH.
    POP R1
    ; Recupera R0 da pilha, na ordem inversa dos PUSH.
    POP R0
    ; Retorna a sub-rotina chamadora usando o endereco salvo na pilha.
    RTS

; Alterna as duas poses do Pac-Man apos um passo valido.
; ----------------------------------------------------------------
; ROTULO: alternaSpritePacman
; FINALIDADE: Muda entre indice 1 e 2 a cada movimento valido.
; ----------------------------------------------------------------
alternaSpritePacman:
    ; Empilha R0 para preservar seu valor durante esta rotina.
    PUSH R0
    ; Empilha R1 para preservar seu valor durante esta rotina.
    PUSH R1
    ; Le a variavel de memoria spritePacman e coloca seu conteudo em R0.
    LOAD R0, spritePacman
    ; Carrega em R1 valor imediato #1; LOADN nao consulta a memoria nesse instante.
    LOADN R1, #1
    ; Compara R0 e R1 e atualiza flags usadas por JEQ/JNE/JLE.
    CMP R0, R1
    ; Desvia para proximaBocaFechada quando o resultado da comparacao anterior indica igualdade.
    JEQ proximaBocaFechada
    ; Carrega em R0 valor imediato #1; LOADN nao consulta a memoria nesse instante.
    LOADN R0, #1
    ; Salto incondicional para salvaSpritePacman; nao empilha endereco de retorno.
    JMP salvaSpritePacman
; ----------------------------------------------------------------
; ROTULO: proximaBocaFechada
; FINALIDADE: Seleciona sprite 2, representando outra posicao da boca.
; ----------------------------------------------------------------
proximaBocaFechada:
    ; Carrega em R0 valor imediato #2; LOADN nao consulta a memoria nesse instante.
    LOADN R0, #2
; ----------------------------------------------------------------
; ROTULO: salvaSpritePacman
; FINALIDADE: Grava o sprite escolhido na memoria e restaura registradores.
; ----------------------------------------------------------------
salvaSpritePacman:
    ; Armazena o valor de R0 na variavel spritePacman.
    STORE spritePacman, R0
    ; Recupera R1 da pilha, na ordem inversa dos PUSH.
    POP R1
    ; Recupera R0 da pilha, na ordem inversa dos PUSH.
    POP R0
    ; Retorna a sub-rotina chamadora usando o endereco salvo na pilha.
    RTS

; ================================================================
; QUATRO FANTASMAS - POSICOES E COMPORTAMENTOS
; 0 G: perseguir Pac-Man
; 1 H: mirar duas colunas a frente do Pac-Man
; 2 I: canto superior esquerdo (patrulha)
; 3 J: canto inferior direito (patrulha)
; Nas fases alternadas, os fantasmas 2/3 perseguem o Pac-Man.
; ================================================================
; ----------------------------------------------------------------
; ROTULO: iniciaFantasmas
; FINALIDADE: Define posicoes iniciais e anteriores dos quatro inimigos, inclusive na area da casa central.
; ----------------------------------------------------------------
iniciaFantasmas:
    ; Empilha R0 para preservar seu valor durante esta rotina.
    PUSH R0
    ; Empilha R1 para preservar seu valor durante esta rotina.
    PUSH R1
    ; Empilha R2 para preservar seu valor durante esta rotina.
    PUSH R2
    ; Empilha R7 para preservar seu valor durante esta rotina.
    PUSH R7
    ; Carrega em R7 endereco de memoria do simbolo posFantasmas; LOADN nao consulta a memoria nesse instante.
    LOADN R7, #posFantasmas
    ; Carrega em R0 valor imediato #459; LOADN nao consulta a memoria nesse instante.
    LOADN R0, #459
    ; Escreve R0 na memoria apontada por R7; acesso indireto.
    STOREI R7, R0
    ; Incrementa R7 em uma unidade; frequente nos contadores e nos movimentos horizontais.
    INC R7
    ; Carrega em R0 valor imediato #539; LOADN nao consulta a memoria nesse instante.
    LOADN R0, #539
    ; Escreve R0 na memoria apontada por R7; acesso indireto.
    STOREI R7, R0
    ; Incrementa R7 em uma unidade; frequente nos contadores e nos movimentos horizontais.
    INC R7
    ; Carrega em R0 valor imediato #578; LOADN nao consulta a memoria nesse instante.
    LOADN R0, #578
    ; Escreve R0 na memoria apontada por R7; acesso indireto.
    STOREI R7, R0
    ; Incrementa R7 em uma unidade; frequente nos contadores e nos movimentos horizontais.
    INC R7
    ; Carrega em R0 valor imediato #581; LOADN nao consulta a memoria nesse instante.
    LOADN R0, #581
    ; Escreve R0 na memoria apontada por R7; acesso indireto.
    STOREI R7, R0
    ; Carrega em R7 endereco de memoria do simbolo antFantasmas; LOADN nao consulta a memoria nesse instante.
    LOADN R7, #antFantasmas
    ; Carrega em R0 valor imediato #499; LOADN nao consulta a memoria nesse instante.
    LOADN R0, #499
    ; Escreve R0 na memoria apontada por R7; acesso indireto.
    STOREI R7, R0
    ; Incrementa R7 em uma unidade; frequente nos contadores e nos movimentos horizontais.
    INC R7
    ; Carrega em R0 valor imediato #579; LOADN nao consulta a memoria nesse instante.
    LOADN R0, #579
    ; Escreve R0 na memoria apontada por R7; acesso indireto.
    STOREI R7, R0
    ; Incrementa R7 em uma unidade; frequente nos contadores e nos movimentos horizontais.
    INC R7
    ; Carrega em R0 valor imediato #577; LOADN nao consulta a memoria nesse instante.
    LOADN R0, #577
    ; Escreve R0 na memoria apontada por R7; acesso indireto.
    STOREI R7, R0
    ; Incrementa R7 em uma unidade; frequente nos contadores e nos movimentos horizontais.
    INC R7
    ; Carrega em R0 valor imediato #582; LOADN nao consulta a memoria nesse instante.
    LOADN R0, #582
    ; Escreve R0 na memoria apontada por R7; acesso indireto.
    STOREI R7, R0
    ; Recupera R7 da pilha, na ordem inversa dos PUSH.
    POP R7
    ; Recupera R2 da pilha, na ordem inversa dos PUSH.
    POP R2
    ; Recupera R1 da pilha, na ordem inversa dos PUSH.
    POP R1
    ; Recupera R0 da pilha, na ordem inversa dos PUSH.
    POP R0
    ; Retorna a sub-rotina chamadora usando o endereco salvo na pilha.
    RTS

; ----------------------------------------------------------------
; ROTULO: desenhaTodosFantasmas
; FINALIDADE: Percorre as quatro entradas do vetor de posicoes e desenha cada fantasma.
; ----------------------------------------------------------------
desenhaTodosFantasmas:
    ; Empilha R0 para preservar seu valor durante esta rotina.
    PUSH R0
    ; Empilha R1 para preservar seu valor durante esta rotina.
    PUSH R1
    ; Empilha R2 para preservar seu valor durante esta rotina.
    PUSH R2
    ; Empilha R7 para preservar seu valor durante esta rotina.
    PUSH R7
    ; Carrega em R2 valor imediato #0; LOADN nao consulta a memoria nesse instante.
    LOADN R2, #0
; ----------------------------------------------------------------
; ROTULO: desenhaGhostLoop
; FINALIDADE: Itera pelos indices 0 a 3 e repassa indice e posicao para desenhaSpriteFantasma.
; ----------------------------------------------------------------
desenhaGhostLoop:
    ; Carrega em R0 valor imediato #4; LOADN nao consulta a memoria nesse instante.
    LOADN R0, #4
    ; Compara R2 e R0 e atualiza flags usadas por JEQ/JNE/JLE.
    CMP R2, R0
    ; Desvia para fimDesenhaGhost quando o resultado da comparacao anterior indica igualdade.
    JEQ fimDesenhaGhost
    ; Carrega em R7 endereco de memoria do simbolo posFantasmas; LOADN nao consulta a memoria nesse instante.
    LOADN R7, #posFantasmas
    ; Soma R7 + R2, salvando o resultado em R7.
    ADD R7, R7, R2
    ; Le indiretamente memoria[R7] e copia o valor para R1.
    LOADI R1, R7
    ; Chama a sub-rotina desenhaSpriteFantasma; endereco de retorno vai para a pilha.
    CALL desenhaSpriteFantasma
    ; Incrementa R2 em uma unidade; frequente nos contadores e nos movimentos horizontais.
    INC R2
    ; Salto incondicional para desenhaGhostLoop; nao empilha endereco de retorno.
    JMP desenhaGhostLoop
; ----------------------------------------------------------------
; ROTULO: fimDesenhaGhost
; FINALIDADE: Finaliza desenho dos quatro inimigos e restaura registradores.
; ----------------------------------------------------------------
fimDesenhaGhost:
    ; Recupera R7 da pilha, na ordem inversa dos PUSH.
    POP R7
    ; Recupera R2 da pilha, na ordem inversa dos PUSH.
    POP R2
    ; Recupera R1 da pilha, na ordem inversa dos PUSH.
    POP R1
    ; Recupera R0 da pilha, na ordem inversa dos PUSH.
    POP R0
    ; Retorna a sub-rotina chamadora usando o endereco salvo na pilha.
    RTS

; ================================================================
; DESENHO DE FANTASMAS PERSONALIZADOS
; Entrada: R2 = indice 0..3, R1 = posicao do fantasma
; 0 -> sprite 3 vermelho; 1 -> sprite 4 rosa
; 2 -> sprite 5 ciano;    3 -> sprite 6 oliva (mais proximo
; do laranja na paleta de 16 cores disponivel).
; Cor aplicada apenas ao OUTCHAR; nao altera o mapa.
; ================================================================
; ----------------------------------------------------------------
; ROTULO: desenhaSpriteFantasma
; FINALIDADE: Escolhe indice de caractere e cor a partir do numero do inimigo. Usa sprite 10 para o rosa.
; ----------------------------------------------------------------
desenhaSpriteFantasma:
    ; Empilha R0 para preservar seu valor durante esta rotina.
    PUSH R0
    ; Empilha R7 para preservar seu valor durante esta rotina.
    PUSH R7
    ; Carrega em R0 valor imediato #3; LOADN nao consulta a memoria nesse instante.
    LOADN R0, #3
    ; Soma R0 + R2, salvando o resultado em R0.
    ADD R0, R0, R2
    ; Carrega em R7 valor imediato #0; LOADN nao consulta a memoria nesse instante.
    LOADN R7, #0
    ; Compara R2 e R7 e atualiza flags usadas por JEQ/JNE/JLE.
    CMP R2, R7
    ; Desvia para corGhostVermelha quando o resultado da comparacao anterior indica igualdade.
    JEQ corGhostVermelha
    ; Carrega em R7 valor imediato #1; LOADN nao consulta a memoria nesse instante.
    LOADN R7, #1
    ; Compara R2 e R7 e atualiza flags usadas por JEQ/JNE/JLE.
    CMP R2, R7
    ; Desvia para corGhostRosa quando o resultado da comparacao anterior indica igualdade.
    JEQ corGhostRosa
    ; Carrega em R7 valor imediato #2; LOADN nao consulta a memoria nesse instante.
    LOADN R7, #2
    ; Compara R2 e R7 e atualiza flags usadas por JEQ/JNE/JLE.
    CMP R2, R7
    ; Desvia para corGhostCiano quando o resultado da comparacao anterior indica igualdade.
    JEQ corGhostCiano
    ; Carrega em R7 cor oliva 3 deslocada em 256; LOADN nao consulta a memoria nesse instante.
    LOADN R7, #768
    ; Salto incondicional para imprimeSpriteGhost; nao empilha endereco de retorno.
    JMP imprimeSpriteGhost
; ----------------------------------------------------------------
; ROTULO: corGhostVermelha
; FINALIDADE: Seleciona deslocamento vermelho de cor (9*256).
; ----------------------------------------------------------------
corGhostVermelha:
    ; Carrega em R7 cor vermelha 9 deslocada em 256; LOADN nao consulta a memoria nesse instante.
    LOADN R7, #2304
    ; Salto incondicional para imprimeSpriteGhost; nao empilha endereco de retorno.
    JMP imprimeSpriteGhost
; ----------------------------------------------------------------
; ROTULO: corGhostRosa
; FINALIDADE: Corrige o indice do sprite do Pinky para 10 e seleciona rosa (13*256).
; ----------------------------------------------------------------
corGhostRosa:
    ; Carrega em R0 valor imediato #10; LOADN nao consulta a memoria nesse instante.
    LOADN R0, #10
    ; Carrega em R7 cor rosa 13 deslocada em 256; LOADN nao consulta a memoria nesse instante.
    LOADN R7, #3328
    ; Salto incondicional para imprimeSpriteGhost; nao empilha endereco de retorno.
    JMP imprimeSpriteGhost
; ----------------------------------------------------------------
; ROTULO: corGhostCiano
; FINALIDADE: Seleciona ciano (6*256).
; ----------------------------------------------------------------
corGhostCiano:
    ; Carrega em R7 cor ciano 6 deslocada em 256; LOADN nao consulta a memoria nesse instante.
    LOADN R7, #1536
; ----------------------------------------------------------------
; ROTULO: imprimeSpriteGhost
; FINALIDADE: Soma codigo de caractere com deslocamento de cor e executa OUTCHAR.
; ----------------------------------------------------------------
imprimeSpriteGhost:
    ; Soma R0 + R7, salvando o resultado em R0.
    ADD R0, R0, R7
    ; Exibe o caractere/cor codificado em R0 na posicao linear de video indicada por R1.
    OUTCHAR R0, R1
    ; Recupera R7 da pilha, na ordem inversa dos PUSH.
    POP R7
    ; Recupera R0 da pilha, na ordem inversa dos PUSH.
    POP R0
    ; Retorna a sub-rotina chamadora usando o endereco salvo na pilha.
    RTS

; ----------------------------------------------------------------
; ROTULO: apagaTodosFantasmas
; FINALIDADE: Antes de respawn, restaura o conteudo logico nas quatro posicoes ocupadas.
; ----------------------------------------------------------------
apagaTodosFantasmas:
    ; Empilha R0 para preservar seu valor durante esta rotina.
    PUSH R0
    ; Empilha R1 para preservar seu valor durante esta rotina.
    PUSH R1
    ; Empilha R2 para preservar seu valor durante esta rotina.
    PUSH R2
    ; Empilha R7 para preservar seu valor durante esta rotina.
    PUSH R7
    ; Carrega em R2 valor imediato #0; LOADN nao consulta a memoria nesse instante.
    LOADN R2, #0
; ----------------------------------------------------------------
; ROTULO: apagaGhostLoop
; FINALIDADE: Percorre os quatro inimigos e chama restauraCelula na posicao de cada um.
; ----------------------------------------------------------------
apagaGhostLoop:
    ; Carrega em R0 valor imediato #4; LOADN nao consulta a memoria nesse instante.
    LOADN R0, #4
    ; Compara R2 e R0 e atualiza flags usadas por JEQ/JNE/JLE.
    CMP R2, R0
    ; Desvia para fimApagaGhost quando o resultado da comparacao anterior indica igualdade.
    JEQ fimApagaGhost
    ; Carrega em R7 endereco de memoria do simbolo posFantasmas; LOADN nao consulta a memoria nesse instante.
    LOADN R7, #posFantasmas
    ; Soma R7 + R2, salvando o resultado em R7.
    ADD R7, R7, R2
    ; Le indiretamente memoria[R7] e copia o valor para R1.
    LOADI R1, R7
    ; Chama a sub-rotina restauraCelula; endereco de retorno vai para a pilha.
    CALL restauraCelula
    ; Incrementa R2 em uma unidade; frequente nos contadores e nos movimentos horizontais.
    INC R2
    ; Salto incondicional para apagaGhostLoop; nao empilha endereco de retorno.
    JMP apagaGhostLoop
; ----------------------------------------------------------------
; ROTULO: fimApagaGhost
; FINALIDADE: Conclui restauracao das posicoes e retorna.
; ----------------------------------------------------------------
fimApagaGhost:
    ; Recupera R7 da pilha, na ordem inversa dos PUSH.
    POP R7
    ; Recupera R2 da pilha, na ordem inversa dos PUSH.
    POP R2
    ; Recupera R1 da pilha, na ordem inversa dos PUSH.
    POP R1
    ; Recupera R0 da pilha, na ordem inversa dos PUSH.
    POP R0
    ; Retorna a sub-rotina chamadora usando o endereco salvo na pilha.
    RTS

; R1 posicao candidata: define flagDano=1 se houver fantasma
; ----------------------------------------------------------------
; ROTULO: colisaoPosicaoPacman
; FINALIDADE: Verifica se uma posicao candidata do jogador coincide com algum dos quatro fantasmas.
; ----------------------------------------------------------------
colisaoPosicaoPacman:
    ; Empilha R0 para preservar seu valor durante esta rotina.
    PUSH R0
    ; Empilha R1 para preservar seu valor durante esta rotina.
    PUSH R1
    ; Empilha R2 para preservar seu valor durante esta rotina.
    PUSH R2
    ; Empilha R7 para preservar seu valor durante esta rotina.
    PUSH R7
    ; Carrega em R2 valor imediato #0; LOADN nao consulta a memoria nesse instante.
    LOADN R2, #0
; ----------------------------------------------------------------
; ROTULO: loopColisaoPac
; FINALIDADE: Compara R1 com cada posicao do vetor; em caso de igualdade, levanta flagDano.
; ----------------------------------------------------------------
loopColisaoPac:
    ; Carrega em R0 valor imediato #4; LOADN nao consulta a memoria nesse instante.
    LOADN R0, #4
    ; Compara R2 e R0 e atualiza flags usadas por JEQ/JNE/JLE.
    CMP R2, R0
    ; Desvia para fimColisaoPac quando o resultado da comparacao anterior indica igualdade.
    JEQ fimColisaoPac
    ; Carrega em R7 endereco de memoria do simbolo posFantasmas; LOADN nao consulta a memoria nesse instante.
    LOADN R7, #posFantasmas
    ; Soma R7 + R2, salvando o resultado em R7.
    ADD R7, R7, R2
    ; Le indiretamente memoria[R7] e copia o valor para R0.
    LOADI R0, R7
    ; Compara R1 e R0 e atualiza flags usadas por JEQ/JNE/JLE.
    CMP R1, R0
    ; Desvia para proximaColisaoPac quando o resultado da comparacao anterior indica diferenca.
    JNE proximaColisaoPac
    ; Carrega em R0 valor imediato #1; LOADN nao consulta a memoria nesse instante.
    LOADN R0, #1
    ; Armazena o valor de R0 na variavel flagDano.
    STORE flagDano, R0
; ----------------------------------------------------------------
; ROTULO: proximaColisaoPac
; FINALIDADE: Avanca para o proximo fantasma.
; ----------------------------------------------------------------
proximaColisaoPac:
    ; Incrementa R2 em uma unidade; frequente nos contadores e nos movimentos horizontais.
    INC R2
    ; Salto incondicional para loopColisaoPac; nao empilha endereco de retorno.
    JMP loopColisaoPac
; ----------------------------------------------------------------
; ROTULO: fimColisaoPac
; FINALIDADE: Recupera registradores e retorna com a flag em memoria.
; ----------------------------------------------------------------
fimColisaoPac:
    ; Recupera R7 da pilha, na ordem inversa dos PUSH.
    POP R7
    ; Recupera R2 da pilha, na ordem inversa dos PUSH.
    POP R2
    ; Recupera R1 da pilha, na ordem inversa dos PUSH.
    POP R1
    ; Recupera R0 da pilha, na ordem inversa dos PUSH.
    POP R0
    ; Retorna a sub-rotina chamadora usando o endereco salvo na pilha.
    RTS

; ----------------------------------------------------------------
; ROTULO: movimentaTodosFantasmas
; FINALIDADE: Executa a decisao de movimento de cada inimigo e incrementa a fase da IA.
; ----------------------------------------------------------------
movimentaTodosFantasmas:
    ; Empilha R0 para preservar seu valor durante esta rotina.
    PUSH R0
    ; Empilha R1 para preservar seu valor durante esta rotina.
    PUSH R1
    ; Empilha R2 para preservar seu valor durante esta rotina.
    PUSH R2
    ; Empilha R7 para preservar seu valor durante esta rotina.
    PUSH R7
    ; Carrega em R2 valor imediato #0; LOADN nao consulta a memoria nesse instante.
    LOADN R2, #0
; ----------------------------------------------------------------
; ROTULO: moveTodosLoop
; FINALIDADE: Trata um fantasma por vez. Para cedo quando uma colisao e detectada.
; ----------------------------------------------------------------
moveTodosLoop:
    ; Carrega em R0 valor imediato #4; LOADN nao consulta a memoria nesse instante.
    LOADN R0, #4
    ; Compara R2 e R0 e atualiza flags usadas por JEQ/JNE/JLE.
    CMP R2, R0
    ; Desvia para fimMoveTodos quando o resultado da comparacao anterior indica igualdade.
    JEQ fimMoveTodos
    ; Armazena o valor de R2 na variavel indiceFantasma.
    STORE indiceFantasma, R2
    ; Chama a sub-rotina moveUmFantasma; endereco de retorno vai para a pilha.
    CALL moveUmFantasma
    ; Le a variavel de memoria flagDano e coloca seu conteudo em R0.
    LOAD R0, flagDano
    ; Carrega em R1 valor imediato #0; LOADN nao consulta a memoria nesse instante.
    LOADN R1, #0
    ; Compara R0 e R1 e atualiza flags usadas por JEQ/JNE/JLE.
    CMP R0, R1
    ; Desvia para fimMoveTodos quando o resultado da comparacao anterior indica diferenca.
    JNE fimMoveTodos
    ; Incrementa R2 em uma unidade; frequente nos contadores e nos movimentos horizontais.
    INC R2
    ; Salto incondicional para moveTodosLoop; nao empilha endereco de retorno.
    JMP moveTodosLoop
; ----------------------------------------------------------------
; ROTULO: fimMoveTodos
; FINALIDADE: Atualiza faseIA em ciclo de 28 passos antes de encerrar a rodada.
; ----------------------------------------------------------------
fimMoveTodos:
    ; Alterna patrulha/perseguicao periodicamente
    ; Le a variavel de memoria faseIA e coloca seu conteudo em R0.
    LOAD R0, faseIA
    ; Incrementa R0 em uma unidade; frequente nos contadores e nos movimentos horizontais.
    INC R0
    ; Carrega em R1 valor imediato #28; LOADN nao consulta a memoria nesse instante.
    LOADN R1, #28
    ; Compara R0 e R1 e atualiza flags usadas por JEQ/JNE/JLE.
    CMP R0, R1
    ; Desvia para salvaFaseIA quando o resultado da comparacao anterior indica diferenca.
    JNE salvaFaseIA
    ; Carrega em R0 valor imediato #0; LOADN nao consulta a memoria nesse instante.
    LOADN R0, #0
; ----------------------------------------------------------------
; ROTULO: salvaFaseIA
; FINALIDADE: Armazena fase atual da IA e encerra o procedimento.
; ----------------------------------------------------------------
salvaFaseIA:
    ; Armazena o valor de R0 na variavel faseIA.
    STORE faseIA, R0
    ; Recupera R7 da pilha, na ordem inversa dos PUSH.
    POP R7
    ; Recupera R2 da pilha, na ordem inversa dos PUSH.
    POP R2
    ; Recupera R1 da pilha, na ordem inversa dos PUSH.
    POP R1
    ; Recupera R0 da pilha, na ordem inversa dos PUSH.
    POP R0
    ; Retorna a sub-rotina chamadora usando o endereco salvo na pilha.
    RTS

; ----------------------------------------------------------------
; ROTULO: moveUmFantasma
; FINALIDADE: Rotina de navegacao de um inimigo: saida da casa, escolha de alvo, avaliacao de vizinhos e movimentacao.
; ----------------------------------------------------------------
moveUmFantasma:
    ; Empilha R0 para preservar seu valor durante esta rotina.
    PUSH R0
    ; Empilha R1 para preservar seu valor durante esta rotina.
    PUSH R1
    ; Empilha R2 para preservar seu valor durante esta rotina.
    PUSH R2
    ; Empilha R3 para preservar seu valor durante esta rotina.
    PUSH R3
    ; Empilha R4 para preservar seu valor durante esta rotina.
    PUSH R4
    ; Empilha R7 para preservar seu valor durante esta rotina.
    PUSH R7
    ; Le a variavel de memoria indiceFantasma e coloca seu conteudo em R2.
    LOAD R2, indiceFantasma
    ; Carrega em R7 endereco de memoria do simbolo posFantasmas; LOADN nao consulta a memoria nesse instante.
    LOADN R7, #posFantasmas
    ; Soma R7 + R2, salvando o resultado em R7.
    ADD R7, R7, R2
    ; Le indiretamente memoria[R7] e copia o valor para R1.
    LOADI R1, R7
    ; Armazena o valor de R1 na variavel posAtualFantasma.
    STORE posAtualFantasma, R1
    ; Carrega em R7 endereco de memoria do simbolo antFantasmas; LOADN nao consulta a memoria nesse instante.
    LOADN R7, #antFantasmas
    ; Soma R7 + R2, salvando o resultado em R7.
    ADD R7, R7, R2
    ; Le indiretamente memoria[R7] e copia o valor para R0.
    LOADI R0, R7
    ; Armazena o valor de R0 na variavel posAnteriorFantasma.
    STORE posAnteriorFantasma, R0

    ; Fantasmas saem da casa por corredor central conhecido
    ; Carrega em R0 valor imediato #578; LOADN nao consulta a memoria nesse instante.
    LOADN R0, #578
    ; Compara R1 e R0 e atualiza flags usadas por JEQ/JNE/JLE.
    CMP R1, R0
    ; Desvia para saiGhostEsquerda quando o resultado da comparacao anterior indica igualdade.
    JEQ saiGhostEsquerda
    ; Carrega em R0 valor imediato #581; LOADN nao consulta a memoria nesse instante.
    LOADN R0, #581
    ; Compara R1 e R0 e atualiza flags usadas por JEQ/JNE/JLE.
    CMP R1, R0
    ; Desvia para saiGhostDireita quando o resultado da comparacao anterior indica igualdade.
    JEQ saiGhostDireita
    ; Carrega em R0 valor imediato #580; LOADN nao consulta a memoria nesse instante.
    LOADN R0, #580
    ; Compara R1 e R0 e atualiza flags usadas por JEQ/JNE/JLE.
    CMP R1, R0
    ; Desvia para saiGhostDireita quando o resultado da comparacao anterior indica igualdade.
    JEQ saiGhostDireita
    ; Carrega em R0 valor imediato #579; LOADN nao consulta a memoria nesse instante.
    LOADN R0, #579
    ; Compara R1 e R0 e atualiza flags usadas por JEQ/JNE/JLE.
    CMP R1, R0
    ; Desvia para saiGhostCima quando o resultado da comparacao anterior indica igualdade.
    JEQ saiGhostCima
    ; Carrega em R0 valor imediato #539; LOADN nao consulta a memoria nesse instante.
    LOADN R0, #539
    ; Compara R1 e R0 e atualiza flags usadas por JEQ/JNE/JLE.
    CMP R1, R0
    ; Desvia para saiGhostCima quando o resultado da comparacao anterior indica igualdade.
    JEQ saiGhostCima
    ; Carrega em R0 valor imediato #499; LOADN nao consulta a memoria nesse instante.
    LOADN R0, #499
    ; Compara R1 e R0 e atualiza flags usadas por JEQ/JNE/JLE.
    CMP R1, R0
    ; Desvia para saiGhostCima quando o resultado da comparacao anterior indica igualdade.
    JEQ saiGhostCima
    ; Salto incondicional para defineAlvoFantasma; nao empilha endereco de retorno.
    JMP defineAlvoFantasma
; ----------------------------------------------------------------
; ROTULO: saiGhostEsquerda
; FINALIDADE: Passo especial na saida da casa: move uma coluna para direita na representacao linear.
; ----------------------------------------------------------------
saiGhostEsquerda:
    ; Incrementa R1 em uma unidade; frequente nos contadores e nos movimentos horizontais.
    INC R1
    ; Salto incondicional para validaSaidaGhost; nao empilha endereco de retorno.
    JMP validaSaidaGhost
; ----------------------------------------------------------------
; ROTULO: saiGhostDireita
; FINALIDADE: Passo especial na saida da casa: move uma coluna para esquerda.
; ----------------------------------------------------------------
saiGhostDireita:
    ; Decrementa R1 em uma unidade; utilizado em contadores, vidas ou deslocamento para esquerda.
    DEC R1
    ; Salto incondicional para validaSaidaGhost; nao empilha endereco de retorno.
    JMP validaSaidaGhost
; ----------------------------------------------------------------
; ROTULO: saiGhostCima
; FINALIDADE: Passo especial na saida da casa: move uma linha para cima (-40).
; ----------------------------------------------------------------
saiGhostCima:
    ; Subtrai R5 de R1, gravando em R1.
    SUB R1, R1, R5
; ----------------------------------------------------------------
; ROTULO: validaSaidaGhost
; FINALIDADE: Bloqueia saida sobre outro fantasma antes de aplicar o passo predeterminado.
; ----------------------------------------------------------------
validaSaidaGhost:
    ; Chama a sub-rotina posOcupadaOutroGhost; endereco de retorno vai para a pilha.
    CALL posOcupadaOutroGhost
    ; Carrega em R0 valor imediato #1; LOADN nao consulta a memoria nesse instante.
    LOADN R0, #1
    ; Compara R7 e R0 e atualiza flags usadas por JEQ/JNE/JLE.
    CMP R7, R0
    ; Desvia para fimMoveUmFantasma quando o resultado da comparacao anterior indica igualdade.
    JEQ fimMoveUmFantasma
    ; Salto incondicional para aplicaMovimentoGhost; nao empilha endereco de retorno.
    JMP aplicaMovimentoGhost

; Seleciona um alvo conforme indice e fase IA
; ----------------------------------------------------------------
; ROTULO: defineAlvoFantasma
; FINALIDADE: Escolhe comportamento de perseguicao ou patrulha conforme indice do inimigo.
; ----------------------------------------------------------------
defineAlvoFantasma:
    ; Le a variavel de memoria posPacman e coloca seu conteudo em R0.
    LOAD R0, posPacman
    ; Armazena o valor de R0 na variavel alvoFantasma.
    STORE alvoFantasma, R0
    ; Le a variavel de memoria indiceFantasma e coloca seu conteudo em R2.
    LOAD R2, indiceFantasma
    ; Carrega em R0 valor imediato #1; LOADN nao consulta a memoria nesse instante.
    LOADN R0, #1
    ; Compara R2 e R0 e atualiza flags usadas por JEQ/JNE/JLE.
    CMP R2, R0
    ; Desvia para alvoAntecipacao quando o resultado da comparacao anterior indica igualdade.
    JEQ alvoAntecipacao
    ; Carrega em R0 valor imediato #2; LOADN nao consulta a memoria nesse instante.
    LOADN R0, #2
    ; Compara R2 e R0 e atualiza flags usadas por JEQ/JNE/JLE.
    CMP R2, R0
    ; Desvia para alvoPatrulhaEsq quando o resultado da comparacao anterior indica igualdade.
    JEQ alvoPatrulhaEsq
    ; Carrega em R0 valor imediato #3; LOADN nao consulta a memoria nesse instante.
    LOADN R0, #3
    ; Compara R2 e R0 e atualiza flags usadas por JEQ/JNE/JLE.
    CMP R2, R0
    ; Desvia para alvoPatrulhaDir quando o resultado da comparacao anterior indica igualdade.
    JEQ alvoPatrulhaDir
    ; Salto incondicional para comecaBuscaGhost; nao empilha endereco de retorno.
    JMP comecaBuscaGhost
; ----------------------------------------------------------------
; ROTULO: alvoAntecipacao
; FINALIDADE: Para fantasma 1, considera direcao horizontal do Pac-Man.
; ----------------------------------------------------------------
alvoAntecipacao:
    ; Coluna duas casas a frente do Pac-Man, sem sair da tela
    ; Le a variavel de memoria direcaoPacman e coloca seu conteudo em R0.
    LOAD R0, direcaoPacman
    ; Carrega em R7 valor imediato #1; LOADN nao consulta a memoria nesse instante.
    LOADN R7, #1
    ; Compara R0 e R7 e atualiza flags usadas por JEQ/JNE/JLE.
    CMP R0, R7
    ; Desvia para alvoDuasDireita quando o resultado da comparacao anterior indica igualdade.
    JEQ alvoDuasDireita
    ; Carrega em R7 valor imediato #3; LOADN nao consulta a memoria nesse instante.
    LOADN R7, #3
    ; Compara R0 e R7 e atualiza flags usadas por JEQ/JNE/JLE.
    CMP R0, R7
    ; Desvia para alvoDuasEsquerda quando o resultado da comparacao anterior indica igualdade.
    JEQ alvoDuasEsquerda
    ; Salto incondicional para comecaBuscaGhost; nao empilha endereco de retorno.
    JMP comecaBuscaGhost
; ----------------------------------------------------------------
; ROTULO: alvoDuasDireita
; FINALIDADE: Alvo duas colunas a direita da posicao do jogador.
; ----------------------------------------------------------------
alvoDuasDireita:
    ; Le a variavel de memoria posPacman e coloca seu conteudo em R0.
    LOAD R0, posPacman
    ; Incrementa R0 em uma unidade; frequente nos contadores e nos movimentos horizontais.
    INC R0
    ; Incrementa R0 em uma unidade; frequente nos contadores e nos movimentos horizontais.
    INC R0
    ; Armazena o valor de R0 na variavel alvoFantasma.
    STORE alvoFantasma, R0
    ; Salto incondicional para comecaBuscaGhost; nao empilha endereco de retorno.
    JMP comecaBuscaGhost
; ----------------------------------------------------------------
; ROTULO: alvoDuasEsquerda
; FINALIDADE: Alvo duas colunas a esquerda da posicao do jogador.
; ----------------------------------------------------------------
alvoDuasEsquerda:
    ; Le a variavel de memoria posPacman e coloca seu conteudo em R0.
    LOAD R0, posPacman
    ; Decrementa R0 em uma unidade; utilizado em contadores, vidas ou deslocamento para esquerda.
    DEC R0
    ; Decrementa R0 em uma unidade; utilizado em contadores, vidas ou deslocamento para esquerda.
    DEC R0
    ; Armazena o valor de R0 na variavel alvoFantasma.
    STORE alvoFantasma, R0
    ; Salto incondicional para comecaBuscaGhost; nao empilha endereco de retorno.
    JMP comecaBuscaGhost
; ----------------------------------------------------------------
; ROTULO: alvoPatrulhaEsq
; FINALIDADE: Se faseIA <=14, fantasma 2 visa o canto superior esquerdo; fora dessa fase visa o jogador.
; ----------------------------------------------------------------
alvoPatrulhaEsq:
    ; Le a variavel de memoria faseIA e coloca seu conteudo em R0.
    LOAD R0, faseIA
    ; Carrega em R7 valor imediato #14; LOADN nao consulta a memoria nesse instante.
    LOADN R7, #14
    ; Compara R0 e R7 e atualiza flags usadas por JEQ/JNE/JLE.
    CMP R0, R7
    ; Desvia para alvoCantoEsq quando o resultado da comparacao anterior indica menor ou igual.
    JLE alvoCantoEsq
    ; Salto incondicional para comecaBuscaGhost; nao empilha endereco de retorno.
    JMP comecaBuscaGhost
; ----------------------------------------------------------------
; ROTULO: alvoCantoEsq
; FINALIDADE: Seleciona a posicao 242 como alvo de patrulha.
; ----------------------------------------------------------------
alvoCantoEsq:
    ; Carrega em R0 valor imediato #242; LOADN nao consulta a memoria nesse instante.
    LOADN R0, #242
    ; Armazena o valor de R0 na variavel alvoFantasma.
    STORE alvoFantasma, R0
    ; Salto incondicional para comecaBuscaGhost; nao empilha endereco de retorno.
    JMP comecaBuscaGhost
; ----------------------------------------------------------------
; ROTULO: alvoPatrulhaDir
; FINALIDADE: Se faseIA <=14, fantasma 3 visa o canto inferior direito; fora dessa fase visa o jogador.
; ----------------------------------------------------------------
alvoPatrulhaDir:
    ; Le a variavel de memoria faseIA e coloca seu conteudo em R0.
    LOAD R0, faseIA
    ; Carrega em R7 valor imediato #14; LOADN nao consulta a memoria nesse instante.
    LOADN R7, #14
    ; Compara R0 e R7 e atualiza flags usadas por JEQ/JNE/JLE.
    CMP R0, R7
    ; Desvia para alvoCantoDir quando o resultado da comparacao anterior indica menor ou igual.
    JLE alvoCantoDir
    ; Salto incondicional para comecaBuscaGhost; nao empilha endereco de retorno.
    JMP comecaBuscaGhost
; ----------------------------------------------------------------
; ROTULO: alvoCantoDir
; FINALIDADE: Seleciona a posicao 957 como alvo de patrulha.
; ----------------------------------------------------------------
alvoCantoDir:
    ; Carrega em R0 valor imediato #957; LOADN nao consulta a memoria nesse instante.
    LOADN R0, #957
    ; Armazena o valor de R0 na variavel alvoFantasma.
    STORE alvoFantasma, R0

; ----------------------------------------------------------------
; ROTULO: comecaBuscaGhost
; FINALIDADE: Inicializa custo minimo e posicao escolhida para avaliar quatro vizinhos.
; ----------------------------------------------------------------
comecaBuscaGhost:
    ; Carrega em R0 distancia inicial suficientemente alta; LOADN nao consulta a memoria nesse instante.
    LOADN R0, #32767
    ; Armazena o valor de R0 na variavel melhorDistFantasma.
    STORE melhorDistFantasma, R0
    ; Le a variavel de memoria posAtualFantasma e coloca seu conteudo em R0.
    LOAD R0, posAtualFantasma
    ; Armazena o valor de R0 na variavel melhorPosFantasma.
    STORE melhorPosFantasma, R0
    ; Carrega em R2 valor imediato #0; LOADN nao consulta a memoria nesse instante.
    LOADN R2, #0
; ----------------------------------------------------------------
; ROTULO: loopQuatroDirecoes
; FINALIDADE: Para cada direcao 0..3, calcula uma posicao vizinha do fantasma.
; ----------------------------------------------------------------
loopQuatroDirecoes:
    ; Carrega em R0 valor imediato #4; LOADN nao consulta a memoria nesse instante.
    LOADN R0, #4
    ; Compara R2 e R0 e atualiza flags usadas por JEQ/JNE/JLE.
    CMP R2, R0
    ; Desvia para finalBuscaGhost quando o resultado da comparacao anterior indica igualdade.
    JEQ finalBuscaGhost
    ; Le a variavel de memoria posAtualFantasma e coloca seu conteudo em R1.
    LOAD R1, posAtualFantasma
    ; Carrega em R0 valor imediato #0; LOADN nao consulta a memoria nesse instante.
    LOADN R0, #0
    ; Compara R2 e R0 e atualiza flags usadas por JEQ/JNE/JLE.
    CMP R2, R0
    ; Desvia para vizinhoCima quando o resultado da comparacao anterior indica igualdade.
    JEQ vizinhoCima
    ; Carrega em R0 valor imediato #1; LOADN nao consulta a memoria nesse instante.
    LOADN R0, #1
    ; Compara R2 e R0 e atualiza flags usadas por JEQ/JNE/JLE.
    CMP R2, R0
    ; Desvia para vizinhoDireita quando o resultado da comparacao anterior indica igualdade.
    JEQ vizinhoDireita
    ; Carrega em R0 valor imediato #2; LOADN nao consulta a memoria nesse instante.
    LOADN R0, #2
    ; Compara R2 e R0 e atualiza flags usadas por JEQ/JNE/JLE.
    CMP R2, R0
    ; Desvia para vizinhoBaixo quando o resultado da comparacao anterior indica igualdade.
    JEQ vizinhoBaixo
    ; Decrementa R1 em uma unidade; utilizado em contadores, vidas ou deslocamento para esquerda.
    DEC R1
    ; Salto incondicional para validaVizinhoGhost; nao empilha endereco de retorno.
    JMP validaVizinhoGhost
; ----------------------------------------------------------------
; ROTULO: vizinhoCima
; FINALIDADE: Vizinho na linha acima, indice atual menos 40.
; ----------------------------------------------------------------
vizinhoCima:
    ; Subtrai R5 de R1, gravando em R1.
    SUB R1, R1, R5
    ; Salto incondicional para validaVizinhoGhost; nao empilha endereco de retorno.
    JMP validaVizinhoGhost
; ----------------------------------------------------------------
; ROTULO: vizinhoDireita
; FINALIDADE: Vizinho na coluna a direita, indice mais 1.
; ----------------------------------------------------------------
vizinhoDireita:
    ; Incrementa R1 em uma unidade; frequente nos contadores e nos movimentos horizontais.
    INC R1
    ; Salto incondicional para validaVizinhoGhost; nao empilha endereco de retorno.
    JMP validaVizinhoGhost
; ----------------------------------------------------------------
; ROTULO: vizinhoBaixo
; FINALIDADE: Vizinho na linha abaixo, indice mais 40.
; ----------------------------------------------------------------
vizinhoBaixo:
    ; Soma R1 + R5, salvando o resultado em R1.
    ADD R1, R1, R5
; ----------------------------------------------------------------
; ROTULO: validaVizinhoGhost
; FINALIDADE: Rejeita porta da casa, indice invalido, paredes, outros inimigos e recuo imediato; mede distancia restante.
; ----------------------------------------------------------------
validaVizinhoGhost:
    ; Impede que fantasmas que ja sairam voltem
    ; pela porta estreita da casa (499 e 500).
    ; As rotinas saiGhost... continuam autorizadas
    ; a usar a porta durante a saida inicial.
    ; Carrega em R0 valor imediato #499; LOADN nao consulta a memoria nesse instante.
    LOADN R0, #499
    ; Compara R1 e R0 e atualiza flags usadas por JEQ/JNE/JLE.
    CMP R1, R0
    ; Desvia para proxVizinhoGhost quando o resultado da comparacao anterior indica igualdade.
    JEQ proxVizinhoGhost
    ; Carrega em R0 valor imediato #500; LOADN nao consulta a memoria nesse instante.
    LOADN R0, #500
    ; Compara R1 e R0 e atualiza flags usadas por JEQ/JNE/JLE.
    CMP R1, R0
    ; Desvia para proxVizinhoGhost quando o resultado da comparacao anterior indica igualdade.
    JEQ proxVizinhoGhost
    ; Verifica limites antes de LOADI
    ; Carrega em R0 valor imediato #1199; LOADN nao consulta a memoria nesse instante.
    LOADN R0, #1199
    ; Compara R1 e R0 e atualiza flags usadas por JEQ/JNE/JLE.
    CMP R1, R0
    ; Desvia para vizinhoDentroTela quando o resultado da comparacao anterior indica menor ou igual.
    JLE vizinhoDentroTela
    ; Salto incondicional para proxVizinhoGhost; nao empilha endereco de retorno.
    JMP proxVizinhoGhost
; ----------------------------------------------------------------
; ROTULO: vizinhoDentroTela
; FINALIDADE: Consulta parede e ocupacao e calcula pontuacao Manhattan de vizinho valido.
; ----------------------------------------------------------------
vizinhoDentroTela:
    ; Copia conteudo de R6 para R7, preservando a origem.
    MOV R7, R6
    ; Soma R7 + R1, salvando o resultado em R7.
    ADD R7, R7, R1
    ; Le indiretamente memoria[R7] e copia o valor para R0.
    LOADI R0, R7
    ; Carrega em R7 simbolo logico de parede; LOADN nao consulta a memoria nesse instante.
    LOADN R7, #'#'
    ; Compara R0 e R7 e atualiza flags usadas por JEQ/JNE/JLE.
    CMP R0, R7
    ; Desvia para proxVizinhoGhost quando o resultado da comparacao anterior indica igualdade.
    JEQ proxVizinhoGhost
    ; impede entrar em outros fantasmas
    ; Chama a sub-rotina posOcupadaOutroGhost; endereco de retorno vai para a pilha.
    CALL posOcupadaOutroGhost
    ; Carrega em R0 valor imediato #1; LOADN nao consulta a memoria nesse instante.
    LOADN R0, #1
    ; Compara R7 e R0 e atualiza flags usadas por JEQ/JNE/JLE.
    CMP R7, R0
    ; Desvia para proxVizinhoGhost quando o resultado da comparacao anterior indica igualdade.
    JEQ proxVizinhoGhost
    ; evita voltar imediatamente exceto se sem caminho
    ; Le a variavel de memoria posAnteriorFantasma e coloca seu conteudo em R0.
    LOAD R0, posAnteriorFantasma
    ; Compara R1 e R0 e atualiza flags usadas por JEQ/JNE/JLE.
    CMP R1, R0
    ; Desvia para proxVizinhoGhost quando o resultado da comparacao anterior indica igualdade.
    JEQ proxVizinhoGhost
    ; preserva candidato R1 e contador R2 durante distancia
    ; Chama a sub-rotina distanciaDoAlvo; endereco de retorno vai para a pilha.
    CALL distanciaDoAlvo
    ; Le a variavel de memoria melhorDistFantasma e coloca seu conteudo em R7.
    LOAD R7, melhorDistFantasma
    ; Compara R7 e R0 e atualiza flags usadas por JEQ/JNE/JLE.
    CMP R7, R0
    ; Desvia para proxVizinhoGhost quando o resultado da comparacao anterior indica menor ou igual.
    JLE proxVizinhoGhost
    ; Armazena o valor de R0 na variavel melhorDistFantasma.
    STORE melhorDistFantasma, R0
    ; Armazena o valor de R1 na variavel melhorPosFantasma.
    STORE melhorPosFantasma, R1
; ----------------------------------------------------------------
; ROTULO: proxVizinhoGhost
; FINALIDADE: Descarta a opcao corrente ou avanca para a proxima direcao.
; ----------------------------------------------------------------
proxVizinhoGhost:
    ; Incrementa R2 em uma unidade; frequente nos contadores e nos movimentos horizontais.
    INC R2
    ; Salto incondicional para loopQuatroDirecoes; nao empilha endereco de retorno.
    JMP loopQuatroDirecoes

; ----------------------------------------------------------------
; ROTULO: finalBuscaGhost
; FINALIDADE: Se nenhum vizinho novo foi escolhido, considera voltar para a posicao anterior como saida de beco.
; ----------------------------------------------------------------
finalBuscaGhost:
    ; Le a variavel de memoria melhorPosFantasma e coloca seu conteudo em R1.
    LOAD R1, melhorPosFantasma
    ; Le a variavel de memoria posAtualFantasma e coloca seu conteudo em R0.
    LOAD R0, posAtualFantasma
    ; Compara R1 e R0 e atualiza flags usadas por JEQ/JNE/JLE.
    CMP R1, R0
    ; Desvia para aplicaMovimentoGhost quando o resultado da comparacao anterior indica diferenca.
    JNE aplicaMovimentoGhost
    ; Beco sem saida: pode voltar, mas nao sobre outros fantasmas
    ; Le a variavel de memoria posAnteriorFantasma e coloca seu conteudo em R1.
    LOAD R1, posAnteriorFantasma
    ; Le a variavel de memoria posAtualFantasma e coloca seu conteudo em R0.
    LOAD R0, posAtualFantasma
    ; Compara R1 e R0 e atualiza flags usadas por JEQ/JNE/JLE.
    CMP R1, R0
    ; Desvia para fimMoveUmFantasma quando o resultado da comparacao anterior indica igualdade.
    JEQ fimMoveUmFantasma
    ; Chama a sub-rotina posOcupadaOutroGhost; endereco de retorno vai para a pilha.
    CALL posOcupadaOutroGhost
    ; Carrega em R0 valor imediato #1; LOADN nao consulta a memoria nesse instante.
    LOADN R0, #1
    ; Compara R7 e R0 e atualiza flags usadas por JEQ/JNE/JLE.
    CMP R7, R0
    ; Desvia para fimMoveUmFantasma quando o resultado da comparacao anterior indica igualdade.
    JEQ fimMoveUmFantasma
    ; Copia conteudo de R6 para R7, preservando a origem.
    MOV R7, R6
    ; Soma R7 + R1, salvando o resultado em R7.
    ADD R7, R7, R1
    ; Le indiretamente memoria[R7] e copia o valor para R0.
    LOADI R0, R7
    ; Carrega em R7 simbolo logico de parede; LOADN nao consulta a memoria nesse instante.
    LOADN R7, #'#'
    ; Compara R0 e R7 e atualiza flags usadas por JEQ/JNE/JLE.
    CMP R0, R7
    ; Desvia para fimMoveUmFantasma quando o resultado da comparacao anterior indica igualdade.
    JEQ fimMoveUmFantasma

; ----------------------------------------------------------------
; ROTULO: aplicaMovimentoGhost
; FINALIDADE: Compara destino com Pac-Man. Em contato, sinaliza dano antes de alterar os sprites.
; ----------------------------------------------------------------
aplicaMovimentoGhost:
    ; Colisao contra Pac-Man, sem corromper pilha
    ; Le a variavel de memoria posPacman e coloca seu conteudo em R0.
    LOAD R0, posPacman
    ; Compara R1 e R0 e atualiza flags usadas por JEQ/JNE/JLE.
    CMP R1, R0
    ; Desvia para desenhaMovimentoGhost quando o resultado da comparacao anterior indica diferenca.
    JNE desenhaMovimentoGhost
    ; Carrega em R0 valor imediato #1; LOADN nao consulta a memoria nesse instante.
    LOADN R0, #1
    ; Armazena o valor de R0 na variavel flagDano.
    STORE flagDano, R0
    ; Salto incondicional para fimMoveUmFantasma; nao empilha endereco de retorno.
    JMP fimMoveUmFantasma

; ----------------------------------------------------------------
; ROTULO: desenhaMovimentoGhost
; FINALIDADE: Restaura a celula antiga, atualiza posicao anterior e atual e desenha o novo sprite.
; ----------------------------------------------------------------
desenhaMovimentoGhost:
    ; Empilha R1 para preservar seu valor durante esta rotina.
    PUSH R1
    ; Le a variavel de memoria posAtualFantasma e coloca seu conteudo em R1.
    LOAD R1, posAtualFantasma
    ; Chama a sub-rotina restauraCelula; endereco de retorno vai para a pilha.
    CALL restauraCelula
    ; Recupera R1 da pilha, na ordem inversa dos PUSH.
    POP R1
    ; Atualiza anterior e atual no vetor apropriado
    ; Le a variavel de memoria indiceFantasma e coloca seu conteudo em R2.
    LOAD R2, indiceFantasma
    ; Carrega em R7 endereco de memoria do simbolo antFantasmas; LOADN nao consulta a memoria nesse instante.
    LOADN R7, #antFantasmas
    ; Soma R7 + R2, salvando o resultado em R7.
    ADD R7, R7, R2
    ; Le a variavel de memoria posAtualFantasma e coloca seu conteudo em R0.
    LOAD R0, posAtualFantasma
    ; Escreve R0 na memoria apontada por R7; acesso indireto.
    STOREI R7, R0
    ; Carrega em R7 endereco de memoria do simbolo posFantasmas; LOADN nao consulta a memoria nesse instante.
    LOADN R7, #posFantasmas
    ; Soma R7 + R2, salvando o resultado em R7.
    ADD R7, R7, R2
    ; Escreve R1 na memoria apontada por R7; acesso indireto.
    STOREI R7, R1
    ; Chama a sub-rotina desenhaSpriteFantasma; endereco de retorno vai para a pilha.
    CALL desenhaSpriteFantasma

; ----------------------------------------------------------------
; ROTULO: fimMoveUmFantasma
; FINALIDADE: Recupera todos os registradores da rotina e retorna.
; ----------------------------------------------------------------
fimMoveUmFantasma:
    ; Recupera R7 da pilha, na ordem inversa dos PUSH.
    POP R7
    ; Recupera R4 da pilha, na ordem inversa dos PUSH.
    POP R4
    ; Recupera R3 da pilha, na ordem inversa dos PUSH.
    POP R3
    ; Recupera R2 da pilha, na ordem inversa dos PUSH.
    POP R2
    ; Recupera R1 da pilha, na ordem inversa dos PUSH.
    POP R1
    ; Recupera R0 da pilha, na ordem inversa dos PUSH.
    POP R0
    ; Retorna a sub-rotina chamadora usando o endereco salvo na pilha.
    RTS

; Se R1 ocupado por outro fantasma, R7=1, senao R7=0
; Preserva R0 R1 R2; usa memoria indiceFantasma
; ----------------------------------------------------------------
; ROTULO: posOcupadaOutroGhost
; FINALIDADE: Checa se R1 esta ocupado por outro fantasma; resultado devolvido em R7 (1 sim, 0 nao).
; ----------------------------------------------------------------
posOcupadaOutroGhost:
    ; Empilha R0 para preservar seu valor durante esta rotina.
    PUSH R0
    ; Empilha R1 para preservar seu valor durante esta rotina.
    PUSH R1
    ; Empilha R2 para preservar seu valor durante esta rotina.
    PUSH R2
    ; Carrega em R7 valor imediato #0; LOADN nao consulta a memoria nesse instante.
    LOADN R7, #0
    ; Carrega em R2 valor imediato #0; LOADN nao consulta a memoria nesse instante.
    LOADN R2, #0
; ----------------------------------------------------------------
; ROTULO: loopGhostOcupado
; FINALIDADE: Percorre vetor de posicoes, ignorando o proprio indiceFantasma.
; ----------------------------------------------------------------
loopGhostOcupado:
    ; Carrega em R0 valor imediato #4; LOADN nao consulta a memoria nesse instante.
    LOADN R0, #4
    ; Compara R2 e R0 e atualiza flags usadas por JEQ/JNE/JLE.
    CMP R2, R0
    ; Desvia para fimGhostOcupado quando o resultado da comparacao anterior indica igualdade.
    JEQ fimGhostOcupado
    ; Le a variavel de memoria indiceFantasma e coloca seu conteudo em R0.
    LOAD R0, indiceFantasma
    ; Compara R2 e R0 e atualiza flags usadas por JEQ/JNE/JLE.
    CMP R2, R0
    ; Desvia para proxGhostOcupado quando o resultado da comparacao anterior indica igualdade.
    JEQ proxGhostOcupado
    ; Carrega em R0 endereco de memoria do simbolo posFantasmas; LOADN nao consulta a memoria nesse instante.
    LOADN R0, #posFantasmas
    ; Soma R0 + R2, salvando o resultado em R0.
    ADD R0, R0, R2
    ; Le indiretamente memoria[R0] e copia o valor para R0.
    LOADI R0, R0
    ; Compara R0 e R1 e atualiza flags usadas por JEQ/JNE/JLE.
    CMP R0, R1
    ; Desvia para proxGhostOcupado quando o resultado da comparacao anterior indica diferenca.
    JNE proxGhostOcupado
    ; Carrega em R7 valor imediato #1; LOADN nao consulta a memoria nesse instante.
    LOADN R7, #1
    ; Salto incondicional para fimGhostOcupado; nao empilha endereco de retorno.
    JMP fimGhostOcupado
; ----------------------------------------------------------------
; ROTULO: proxGhostOcupado
; FINALIDADE: Avanca para verificar proximo inimigo.
; ----------------------------------------------------------------
proxGhostOcupado:
    ; Incrementa R2 em uma unidade; frequente nos contadores e nos movimentos horizontais.
    INC R2
    ; Salto incondicional para loopGhostOcupado; nao empilha endereco de retorno.
    JMP loopGhostOcupado
; ----------------------------------------------------------------
; ROTULO: fimGhostOcupado
; FINALIDADE: Finaliza busca de ocupacao e recupera R0, R1, R2.
; ----------------------------------------------------------------
fimGhostOcupado:
    ; Recupera R2 da pilha, na ordem inversa dos PUSH.
    POP R2
    ; Recupera R1 da pilha, na ordem inversa dos PUSH.
    POP R1
    ; Recupera R0 da pilha, na ordem inversa dos PUSH.
    POP R0
    ; Retorna a sub-rotina chamadora usando o endereco salvo na pilha.
    RTS

; Retorna R0=abs(linhaCandidata-linhaAlvo)+abs(colCandidata-colAlvo)
; R1 candidato; preserva R1,R2,R3,R4,R7
; ----------------------------------------------------------------
; ROTULO: distanciaDoAlvo
; FINALIDADE: Calcula distancia Manhattan = |linhaA-linhaB| + |colA-colB|; resultado em R0.
; ----------------------------------------------------------------
distanciaDoAlvo:
    ; Empilha R1 para preservar seu valor durante esta rotina.
    PUSH R1
    ; Empilha R2 para preservar seu valor durante esta rotina.
    PUSH R2
    ; Empilha R3 para preservar seu valor durante esta rotina.
    PUSH R3
    ; Empilha R4 para preservar seu valor durante esta rotina.
    PUSH R4
    ; Empilha R7 para preservar seu valor durante esta rotina.
    PUSH R7
    ; Copia conteudo de R1 para R0, preservando a origem.
    MOV R0, R1
    ; Carrega em R4 valor imediato #0; LOADN nao consulta a memoria nesse instante.
    LOADN R4, #0
; ----------------------------------------------------------------
; ROTULO: linhaCandidataGhost
; FINALIDADE: Converte indice linear de candidato em linha e coluna por subtracoes de 40.
; ----------------------------------------------------------------
linhaCandidataGhost:
    ; Carrega em R7 valor imediato #39; LOADN nao consulta a memoria nesse instante.
    LOADN R7, #39
    ; Compara R0 e R7 e atualiza flags usadas por JEQ/JNE/JLE.
    CMP R0, R7
    ; Desvia para fimLinhaCandidataGhost quando o resultado da comparacao anterior indica menor ou igual.
    JLE fimLinhaCandidataGhost
    ; Subtrai R5 de R0, gravando em R0.
    SUB R0, R0, R5
    ; Incrementa R4 em uma unidade; frequente nos contadores e nos movimentos horizontais.
    INC R4
    ; Salto incondicional para linhaCandidataGhost; nao empilha endereco de retorno.
    JMP linhaCandidataGhost
; ----------------------------------------------------------------
; ROTULO: fimLinhaCandidataGhost
; FINALIDADE: Guarda coluna candidata e inicia conversao do alvo.
; ----------------------------------------------------------------
fimLinhaCandidataGhost:
    ; Copia conteudo de R0 para R1, preservando a origem.
    MOV R1, R0
    ; Le a variavel de memoria alvoFantasma e coloca seu conteudo em R0.
    LOAD R0, alvoFantasma
    ; Carrega em R2 valor imediato #0; LOADN nao consulta a memoria nesse instante.
    LOADN R2, #0
; ----------------------------------------------------------------
; ROTULO: linhaAlvoGhost
; FINALIDADE: Converte indice linear de alvo em linha e coluna.
; ----------------------------------------------------------------
linhaAlvoGhost:
    ; Carrega em R7 valor imediato #39; LOADN nao consulta a memoria nesse instante.
    LOADN R7, #39
    ; Compara R0 e R7 e atualiza flags usadas por JEQ/JNE/JLE.
    CMP R0, R7
    ; Desvia para fimLinhaAlvoGhost quando o resultado da comparacao anterior indica menor ou igual.
    JLE fimLinhaAlvoGhost
    ; Subtrai R5 de R0, gravando em R0.
    SUB R0, R0, R5
    ; Incrementa R2 em uma unidade; frequente nos contadores e nos movimentos horizontais.
    INC R2
    ; Salto incondicional para linhaAlvoGhost; nao empilha endereco de retorno.
    JMP linhaAlvoGhost
; ----------------------------------------------------------------
; ROTULO: fimLinhaAlvoGhost
; FINALIDADE: Compara linhas para obter diferenca absoluta.
; ----------------------------------------------------------------
fimLinhaAlvoGhost:
    ; Compara R4 e R2 e atualiza flags usadas por JEQ/JNE/JLE.
    CMP R4, R2
    ; Desvia para linhaMenorGhost quando o resultado da comparacao anterior indica menor ou igual.
    JLE linhaMenorGhost
    ; Subtrai R2 de R4, gravando em R4.
    SUB R4, R4, R2
    ; Salto incondicional para colunaDistGhost; nao empilha endereco de retorno.
    JMP colunaDistGhost
; ----------------------------------------------------------------
; ROTULO: linhaMenorGhost
; FINALIDADE: Calcula diferenca de linhas quando linha candidata nao e maior que linha alvo.
; ----------------------------------------------------------------
linhaMenorGhost:
    ; Subtrai R4 de R2, gravando em R4.
    SUB R4, R2, R4
; ----------------------------------------------------------------
; ROTULO: colunaDistGhost
; FINALIDADE: Compara colunas para calcular diferenca absoluta.
; ----------------------------------------------------------------
colunaDistGhost:
    ; Compara R1 e R0 e atualiza flags usadas por JEQ/JNE/JLE.
    CMP R1, R0
    ; Desvia para colunaMenorGhost quando o resultado da comparacao anterior indica menor ou igual.
    JLE colunaMenorGhost
    ; Subtrai R0 de R1, gravando em R1.
    SUB R1, R1, R0
    ; Salto incondicional para somaDistGhost; nao empilha endereco de retorno.
    JMP somaDistGhost
; ----------------------------------------------------------------
; ROTULO: colunaMenorGhost
; FINALIDADE: Calcula diferenca de colunas no caso complementar.
; ----------------------------------------------------------------
colunaMenorGhost:
    ; Subtrai R1 de R0, gravando em R1.
    SUB R1, R0, R1
; ----------------------------------------------------------------
; ROTULO: somaDistGhost
; FINALIDADE: Soma componentes de linha e coluna; devolve distancia final em R0.
; ----------------------------------------------------------------
somaDistGhost:
    ; Soma R4 + R1, salvando o resultado em R0.
    ADD R0, R4, R1
    ; Recupera R7 da pilha, na ordem inversa dos PUSH.
    POP R7
    ; Recupera R4 da pilha, na ordem inversa dos PUSH.
    POP R4
    ; Recupera R3 da pilha, na ordem inversa dos PUSH.
    POP R3
    ; Recupera R2 da pilha, na ordem inversa dos PUSH.
    POP R2
    ; Recupera R1 da pilha, na ordem inversa dos PUSH.
    POP R1
    ; Retorna a sub-rotina chamadora usando o endereco salvo na pilha.
    RTS

; ================================================================
; ROTINAS DE DESENHO REUTILIZADAS DO PROJETO ORIGINAL
; ================================================================
; ----------------------------------------------------------------
; ROTULO: linhaHorizontal
; FINALIDADE: Desenha intervalo [R1,R2) avancando uma coluna; cada celula e gravada por gravaCelula.
; ----------------------------------------------------------------
linhaHorizontal:
    ; Empilha R1 para preservar seu valor durante esta rotina.
    PUSH R1

; ----------------------------------------------------------------
; ROTULO: loopHorizontal
; FINALIDADE: Repete gravaCelula ate atingir final exclusivo R2.
; ----------------------------------------------------------------
loopHorizontal:
    ; Compara R1 e R2 e atualiza flags usadas por JEQ/JNE/JLE.
    CMP R1, R2
    ; Desvia para terminaHorizontal quando o resultado da comparacao anterior indica igualdade.
    JEQ terminaHorizontal

    ; Chama a sub-rotina gravaCelula; endereco de retorno vai para a pilha.
    CALL gravaCelula
    ; Soma R1 + R4, salvando o resultado em R1.
    ADD R1, R1, R4
    ; Salto incondicional para loopHorizontal; nao empilha endereco de retorno.
    JMP loopHorizontal

; ----------------------------------------------------------------
; ROTULO: terminaHorizontal
; FINALIDADE: Restaura cursor inicial e retorna.
; ----------------------------------------------------------------
terminaHorizontal:
    ; Recupera R1 da pilha, na ordem inversa dos PUSH.
    POP R1
    ; Retorna a sub-rotina chamadora usando o endereco salvo na pilha.
    RTS

; Desenha uma linha vertical
; R0 = caractere
; R1 = inicio
; R2 = fim exclusivo
; ----------------------------------------------------------------
; ROTULO: linhaVertical
; FINALIDADE: Desenha intervalo vertical avancando 40 posicoes por linha.
; ----------------------------------------------------------------
linhaVertical:
    ; Empilha R1 para preservar seu valor durante esta rotina.
    PUSH R1

; ----------------------------------------------------------------
; ROTULO: loopVertical
; FINALIDADE: Repete gravaCelula ate atingir R2.
; ----------------------------------------------------------------
loopVertical:
    ; Compara R1 e R2 e atualiza flags usadas por JEQ/JNE/JLE.
    CMP R1, R2
    ; Desvia para terminaVertical quando o resultado da comparacao anterior indica igualdade.
    JEQ terminaVertical

    ; Chama a sub-rotina gravaCelula; endereco de retorno vai para a pilha.
    CALL gravaCelula
    ; Soma R1 + R5, salvando o resultado em R1.
    ADD R1, R1, R5
    ; Salto incondicional para loopVertical; nao empilha endereco de retorno.
    JMP loopVertical

; ----------------------------------------------------------------
; ROTULO: terminaVertical
; FINALIDADE: Restaura cursor inicial e retorna.
; ----------------------------------------------------------------
terminaVertical:
    ; Recupera R1 da pilha, na ordem inversa dos PUSH.
    POP R1
    ; Retorna a sub-rotina chamadora usando o endereco salvo na pilha.
    RTS

; Armazena no mapa e desenha na tela
; R0 = caractere
; R1 = posicao
; ----------------------------------------------------------------
; ROTULO: gravaCelula
; FINALIDADE: Grava simbolo logico no vetor mapa; se for #, renderiza sprite azul 7+12*256=3079.
; ----------------------------------------------------------------
gravaCelula:
    ; Empilha R2 para preservar seu valor durante esta rotina.
    PUSH R2
    ; Empilha R7 para preservar seu valor durante esta rotina.
    PUSH R7

    ; Armazena o caractere logico
    ; Copia conteudo de R6 para R7, preservando a origem.
    MOV R7, R6
    ; Soma R7 + R1, salvando o resultado em R7.
    ADD R7, R7, R1
    ; Escreve R0 na memoria apontada por R7; acesso indireto.
    STOREI R7, R0

    ; Verifica se e parede
    ; Carrega em R2 simbolo logico de parede; LOADN nao consulta a memoria nesse instante.
    LOADN R2, #'#'
    ; Compara R0 e R2 e atualiza flags usadas por JEQ/JNE/JLE.
    CMP R0, R2
    ; Desvia para gravaCelulaNormal quando o resultado da comparacao anterior indica diferenca.
    JNE gravaCelulaNormal

    ; Desenha sprite 7 em azul
    ; Parede personalizada, indice 7, cor azul
    ; Carrega em R2 indice 7 com a cor azul 12 (7+12*256); LOADN nao consulta a memoria nesse instante.
    LOADN R2, #3079
    ; Exibe o caractere/cor codificado em R2 na posicao linear de video indicada por R1.
    OUTCHAR R2, R1
    ; Salto incondicional para fimGravaCelula; nao empilha endereco de retorno.
    JMP fimGravaCelula

; ----------------------------------------------------------------
; ROTULO: gravaCelulaNormal
; FINALIDADE: Quando nao for parede, desenha o caractere logico sem traducao.
; ----------------------------------------------------------------
gravaCelulaNormal:
    ; Exibe o caractere/cor codificado em R0 na posicao linear de video indicada por R1.
    OUTCHAR R0, R1

; ----------------------------------------------------------------
; ROTULO: fimGravaCelula
; FINALIDADE: Restaura registradores auxiliares e retorna.
; ----------------------------------------------------------------
fimGravaCelula:
    ; Recupera R7 da pilha, na ordem inversa dos PUSH.
    POP R7
    ; Recupera R2 da pilha, na ordem inversa dos PUSH.
    POP R2
    ; Retorna a sub-rotina chamadora usando o endereco salvo na pilha.
    RTS

; ================================================================


; ================================================================
; ROTINA COMPARTILHADA: LISTA DE POSICAO E CARACTERE
; R0 = ponteiro dos pares (posicao, caractere com cor)
; 65534 na posicao marca o fim dos dados.
; ================================================================
; ----------------------------------------------------------------
; ROTULO: desenhaTelaCompacta
; FINALIDADE: Percorre pares (posicao, caractere_colorido), que guardam somente celulas visiveis. O valor 65534 encerra a lista.
; ----------------------------------------------------------------
desenhaTelaCompacta:
    ; Empilha R0 para preservar seu valor durante esta rotina.
    PUSH R0
    ; Empilha R1 para preservar seu valor durante esta rotina.
    PUSH R1
    ; Empilha R2 para preservar seu valor durante esta rotina.
    PUSH R2
    ; Empilha R3 para preservar seu valor durante esta rotina.
    PUSH R3
    ; Carrega em R3 valor imediato #65534; LOADN nao consulta a memoria nesse instante.
    LOADN R3, #65534
; ----------------------------------------------------------------
; ROTULO: loopTelaCompacta
; FINALIDADE: Le o indice de tela e o valor colorido do proximo par; desenha usando OUTCHAR e avanca.
; ----------------------------------------------------------------
loopTelaCompacta:
    ; Le indiretamente memoria[R0] e copia o valor para R1.
    LOADI R1, R0
    ; Compara R1 e R3 e atualiza flags usadas por JEQ/JNE/JLE.
    CMP R1, R3
    ; Desvia para fimTelaCompacta quando o resultado da comparacao anterior indica igualdade.
    JEQ fimTelaCompacta
    ; Incrementa R0 em uma unidade; frequente nos contadores e nos movimentos horizontais.
    INC R0
    ; Le indiretamente memoria[R0] e copia o valor para R2.
    LOADI R2, R0
    ; Exibe o caractere/cor codificado em R2 na posicao linear de video indicada por R1.
    OUTCHAR R2, R1
    ; Incrementa R0 em uma unidade; frequente nos contadores e nos movimentos horizontais.
    INC R0
    ; Salto incondicional para loopTelaCompacta; nao empilha endereco de retorno.
    JMP loopTelaCompacta
; ----------------------------------------------------------------
; ROTULO: fimTelaCompacta
; FINALIDADE: Recupera os registradores preservados pela rotina compacta.
; ----------------------------------------------------------------
fimTelaCompacta:
    ; Recupera R3 da pilha, na ordem inversa dos PUSH.
    POP R3
    ; Recupera R2 da pilha, na ordem inversa dos PUSH.
    POP R2
    ; Recupera R1 da pilha, na ordem inversa dos PUSH.
    POP R1
    ; Recupera R0 da pilha, na ordem inversa dos PUSH.
    POP R0
    ; Retorna a sub-rotina chamadora usando o endereco salvo na pilha.
    RTS


; TELA Inicio - somente 667 celulas visiveis
; ===== BLOCO GRAFICO: dadosTelaInicio =====
; Vetor compactado de pares (posicao, caractere+cor) para a tela de abertura.
; Cada par ocupa duas palavras consecutivas. Somente celulas visiveis sao armazenadas.
; O valor 65534 e o marcador de fim da lista de pares.
; Exemplo: posicao 163 seguida de 3103 mostra glifo 31 azul na celula 163.
; Nao e codigo executavel: sao dados gerados da arte original.
dadosTelaInicio: var #1335
    static dadosTelaInicio + #0, #163
    static dadosTelaInicio + #1, #3103
    static dadosTelaInicio + #2, #164
    static dadosTelaInicio + #3, #3103
    static dadosTelaInicio + #4, #165
    static dadosTelaInicio + #5, #3103
    static dadosTelaInicio + #6, #166
    static dadosTelaInicio + #7, #3103
    static dadosTelaInicio + #8, #167
    static dadosTelaInicio + #9, #3103
    static dadosTelaInicio + #10, #168
    static dadosTelaInicio + #11, #3103
    static dadosTelaInicio + #12, #169
    static dadosTelaInicio + #13, #3103
    static dadosTelaInicio + #14, #170
    static dadosTelaInicio + #15, #3103
    static dadosTelaInicio + #16, #171
    static dadosTelaInicio + #17, #3103
    static dadosTelaInicio + #18, #172
    static dadosTelaInicio + #19, #3103
    static dadosTelaInicio + #20, #173
    static dadosTelaInicio + #21, #3103
    static dadosTelaInicio + #22, #174
    static dadosTelaInicio + #23, #3103
    static dadosTelaInicio + #24, #175
    static dadosTelaInicio + #25, #3103
    static dadosTelaInicio + #26, #176
    static dadosTelaInicio + #27, #3103
    static dadosTelaInicio + #28, #177
    static dadosTelaInicio + #29, #3103
    static dadosTelaInicio + #30, #178
    static dadosTelaInicio + #31, #3103
    static dadosTelaInicio + #32, #179
    static dadosTelaInicio + #33, #3103
    static dadosTelaInicio + #34, #180
    static dadosTelaInicio + #35, #3103
    static dadosTelaInicio + #36, #181
    static dadosTelaInicio + #37, #3103
    static dadosTelaInicio + #38, #182
    static dadosTelaInicio + #39, #3103
    static dadosTelaInicio + #40, #183
    static dadosTelaInicio + #41, #3103
    static dadosTelaInicio + #42, #184
    static dadosTelaInicio + #43, #3103
    static dadosTelaInicio + #44, #185
    static dadosTelaInicio + #45, #3103
    static dadosTelaInicio + #46, #186
    static dadosTelaInicio + #47, #3103
    static dadosTelaInicio + #48, #187
    static dadosTelaInicio + #49, #3103
    static dadosTelaInicio + #50, #188
    static dadosTelaInicio + #51, #3103
    static dadosTelaInicio + #52, #189
    static dadosTelaInicio + #53, #3103
    static dadosTelaInicio + #54, #190
    static dadosTelaInicio + #55, #3103
    static dadosTelaInicio + #56, #191
    static dadosTelaInicio + #57, #3103
    static dadosTelaInicio + #58, #192
    static dadosTelaInicio + #59, #3103
    static dadosTelaInicio + #60, #193
    static dadosTelaInicio + #61, #3103
    static dadosTelaInicio + #62, #194
    static dadosTelaInicio + #63, #3103
    static dadosTelaInicio + #64, #195
    static dadosTelaInicio + #65, #3103
    static dadosTelaInicio + #66, #196
    static dadosTelaInicio + #67, #3103
    static dadosTelaInicio + #68, #203
    static dadosTelaInicio + #69, #3103
    static dadosTelaInicio + #70, #204
    static dadosTelaInicio + #71, #3103
    static dadosTelaInicio + #72, #205
    static dadosTelaInicio + #73, #2847
    static dadosTelaInicio + #74, #206
    static dadosTelaInicio + #75, #2847
    static dadosTelaInicio + #76, #207
    static dadosTelaInicio + #77, #2847
    static dadosTelaInicio + #78, #208
    static dadosTelaInicio + #79, #3103
    static dadosTelaInicio + #80, #209
    static dadosTelaInicio + #81, #3103
    static dadosTelaInicio + #82, #210
    static dadosTelaInicio + #83, #3103
    static dadosTelaInicio + #84, #211
    static dadosTelaInicio + #85, #2847
    static dadosTelaInicio + #86, #212
    static dadosTelaInicio + #87, #3103
    static dadosTelaInicio + #88, #213
    static dadosTelaInicio + #89, #3103
    static dadosTelaInicio + #90, #214
    static dadosTelaInicio + #91, #3103
    static dadosTelaInicio + #92, #215
    static dadosTelaInicio + #93, #2847
    static dadosTelaInicio + #94, #216
    static dadosTelaInicio + #95, #2847
    static dadosTelaInicio + #96, #217
    static dadosTelaInicio + #97, #2847
    static dadosTelaInicio + #98, #218
    static dadosTelaInicio + #99, #3103
    static dadosTelaInicio + #100, #219
    static dadosTelaInicio + #101, #3103
    static dadosTelaInicio + #102, #220
    static dadosTelaInicio + #103, #2847
    static dadosTelaInicio + #104, #221
    static dadosTelaInicio + #105, #3103
    static dadosTelaInicio + #106, #222
    static dadosTelaInicio + #107, #3103
    static dadosTelaInicio + #108, #223
    static dadosTelaInicio + #109, #3103
    static dadosTelaInicio + #110, #224
    static dadosTelaInicio + #111, #2847
    static dadosTelaInicio + #112, #225
    static dadosTelaInicio + #113, #3103
    static dadosTelaInicio + #114, #226
    static dadosTelaInicio + #115, #3103
    static dadosTelaInicio + #116, #227
    static dadosTelaInicio + #117, #2847
    static dadosTelaInicio + #118, #228
    static dadosTelaInicio + #119, #3103
    static dadosTelaInicio + #120, #229
    static dadosTelaInicio + #121, #3103
    static dadosTelaInicio + #122, #230
    static dadosTelaInicio + #123, #2847
    static dadosTelaInicio + #124, #231
    static dadosTelaInicio + #125, #3103
    static dadosTelaInicio + #126, #232
    static dadosTelaInicio + #127, #3103
    static dadosTelaInicio + #128, #233
    static dadosTelaInicio + #129, #3103
    static dadosTelaInicio + #130, #234
    static dadosTelaInicio + #131, #2847
    static dadosTelaInicio + #132, #235
    static dadosTelaInicio + #133, #3103
    static dadosTelaInicio + #134, #236
    static dadosTelaInicio + #135, #3103
    static dadosTelaInicio + #136, #243
    static dadosTelaInicio + #137, #3103
    static dadosTelaInicio + #138, #244
    static dadosTelaInicio + #139, #3103
    static dadosTelaInicio + #140, #245
    static dadosTelaInicio + #141, #2847
    static dadosTelaInicio + #142, #246
    static dadosTelaInicio + #143, #3103
    static dadosTelaInicio + #144, #247
    static dadosTelaInicio + #145, #3103
    static dadosTelaInicio + #146, #248
    static dadosTelaInicio + #147, #2847
    static dadosTelaInicio + #148, #249
    static dadosTelaInicio + #149, #3103
    static dadosTelaInicio + #150, #250
    static dadosTelaInicio + #151, #2847
    static dadosTelaInicio + #152, #251
    static dadosTelaInicio + #153, #3103
    static dadosTelaInicio + #154, #252
    static dadosTelaInicio + #155, #2847
    static dadosTelaInicio + #156, #253
    static dadosTelaInicio + #157, #3103
    static dadosTelaInicio + #158, #254
    static dadosTelaInicio + #159, #2847
    static dadosTelaInicio + #160, #255
    static dadosTelaInicio + #161, #2847
    static dadosTelaInicio + #162, #256
    static dadosTelaInicio + #163, #2847
    static dadosTelaInicio + #164, #257
    static dadosTelaInicio + #165, #3103
    static dadosTelaInicio + #166, #258
    static dadosTelaInicio + #167, #3103
    static dadosTelaInicio + #168, #259
    static dadosTelaInicio + #169, #3103
    static dadosTelaInicio + #170, #260
    static dadosTelaInicio + #171, #2847
    static dadosTelaInicio + #172, #261
    static dadosTelaInicio + #173, #2847
    static dadosTelaInicio + #174, #262
    static dadosTelaInicio + #175, #3103
    static dadosTelaInicio + #176, #263
    static dadosTelaInicio + #177, #2847
    static dadosTelaInicio + #178, #264
    static dadosTelaInicio + #179, #2847
    static dadosTelaInicio + #180, #265
    static dadosTelaInicio + #181, #3103
    static dadosTelaInicio + #182, #266
    static dadosTelaInicio + #183, #2847
    static dadosTelaInicio + #184, #267
    static dadosTelaInicio + #185, #3103
    static dadosTelaInicio + #186, #268
    static dadosTelaInicio + #187, #2847
    static dadosTelaInicio + #188, #269
    static dadosTelaInicio + #189, #3103
    static dadosTelaInicio + #190, #270
    static dadosTelaInicio + #191, #2847
    static dadosTelaInicio + #192, #271
    static dadosTelaInicio + #193, #2847
    static dadosTelaInicio + #194, #272
    static dadosTelaInicio + #195, #3103
    static dadosTelaInicio + #196, #273
    static dadosTelaInicio + #197, #3103
    static dadosTelaInicio + #198, #274
    static dadosTelaInicio + #199, #2847
    static dadosTelaInicio + #200, #275
    static dadosTelaInicio + #201, #3103
    static dadosTelaInicio + #202, #276
    static dadosTelaInicio + #203, #3103
    static dadosTelaInicio + #204, #283
    static dadosTelaInicio + #205, #3103
    static dadosTelaInicio + #206, #284
    static dadosTelaInicio + #207, #3103
    static dadosTelaInicio + #208, #285
    static dadosTelaInicio + #209, #2847
    static dadosTelaInicio + #210, #286
    static dadosTelaInicio + #211, #3103
    static dadosTelaInicio + #212, #287
    static dadosTelaInicio + #213, #3103
    static dadosTelaInicio + #214, #288
    static dadosTelaInicio + #215, #2847
    static dadosTelaInicio + #216, #289
    static dadosTelaInicio + #217, #3103
    static dadosTelaInicio + #218, #290
    static dadosTelaInicio + #219, #2847
    static dadosTelaInicio + #220, #291
    static dadosTelaInicio + #221, #3103
    static dadosTelaInicio + #222, #292
    static dadosTelaInicio + #223, #2847
    static dadosTelaInicio + #224, #293
    static dadosTelaInicio + #225, #3103
    static dadosTelaInicio + #226, #294
    static dadosTelaInicio + #227, #2847
    static dadosTelaInicio + #228, #295
    static dadosTelaInicio + #229, #2847
    static dadosTelaInicio + #230, #296
    static dadosTelaInicio + #231, #3103
    static dadosTelaInicio + #232, #297
    static dadosTelaInicio + #233, #3103
    static dadosTelaInicio + #234, #298
    static dadosTelaInicio + #235, #3103
    static dadosTelaInicio + #236, #299
    static dadosTelaInicio + #237, #3103
    static dadosTelaInicio + #238, #300
    static dadosTelaInicio + #239, #2847
    static dadosTelaInicio + #240, #301
    static dadosTelaInicio + #241, #2847
    static dadosTelaInicio + #242, #302
    static dadosTelaInicio + #243, #2847
    static dadosTelaInicio + #244, #303
    static dadosTelaInicio + #245, #2847
    static dadosTelaInicio + #246, #304
    static dadosTelaInicio + #247, #2847
    static dadosTelaInicio + #248, #305
    static dadosTelaInicio + #249, #3103
    static dadosTelaInicio + #250, #306
    static dadosTelaInicio + #251, #2847
    static dadosTelaInicio + #252, #307
    static dadosTelaInicio + #253, #3103
    static dadosTelaInicio + #254, #308
    static dadosTelaInicio + #255, #2847
    static dadosTelaInicio + #256, #309
    static dadosTelaInicio + #257, #3103
    static dadosTelaInicio + #258, #310
    static dadosTelaInicio + #259, #2847
    static dadosTelaInicio + #260, #311
    static dadosTelaInicio + #261, #3103
    static dadosTelaInicio + #262, #312
    static dadosTelaInicio + #263, #2847
    static dadosTelaInicio + #264, #313
    static dadosTelaInicio + #265, #3103
    static dadosTelaInicio + #266, #314
    static dadosTelaInicio + #267, #2847
    static dadosTelaInicio + #268, #315
    static dadosTelaInicio + #269, #3103
    static dadosTelaInicio + #270, #316
    static dadosTelaInicio + #271, #3103
    static dadosTelaInicio + #272, #323
    static dadosTelaInicio + #273, #3103
    static dadosTelaInicio + #274, #324
    static dadosTelaInicio + #275, #3103
    static dadosTelaInicio + #276, #325
    static dadosTelaInicio + #277, #2847
    static dadosTelaInicio + #278, #326
    static dadosTelaInicio + #279, #2847
    static dadosTelaInicio + #280, #327
    static dadosTelaInicio + #281, #2847
    static dadosTelaInicio + #282, #328
    static dadosTelaInicio + #283, #3103
    static dadosTelaInicio + #284, #329
    static dadosTelaInicio + #285, #3103
    static dadosTelaInicio + #286, #330
    static dadosTelaInicio + #287, #2847
    static dadosTelaInicio + #288, #331
    static dadosTelaInicio + #289, #2847
    static dadosTelaInicio + #290, #332
    static dadosTelaInicio + #291, #2847
    static dadosTelaInicio + #292, #333
    static dadosTelaInicio + #293, #3103
    static dadosTelaInicio + #294, #334
    static dadosTelaInicio + #295, #2847
    static dadosTelaInicio + #296, #335
    static dadosTelaInicio + #297, #3103
    static dadosTelaInicio + #298, #336
    static dadosTelaInicio + #299, #3103
    static dadosTelaInicio + #300, #337
    static dadosTelaInicio + #301, #3103
    static dadosTelaInicio + #302, #338
    static dadosTelaInicio + #303, #3103
    static dadosTelaInicio + #304, #339
    static dadosTelaInicio + #305, #3103
    static dadosTelaInicio + #306, #340
    static dadosTelaInicio + #307, #2847
    static dadosTelaInicio + #308, #341
    static dadosTelaInicio + #309, #3103
    static dadosTelaInicio + #310, #342
    static dadosTelaInicio + #311, #2847
    static dadosTelaInicio + #312, #343
    static dadosTelaInicio + #313, #3103
    static dadosTelaInicio + #314, #344
    static dadosTelaInicio + #315, #2847
    static dadosTelaInicio + #316, #345
    static dadosTelaInicio + #317, #3103
    static dadosTelaInicio + #318, #346
    static dadosTelaInicio + #319, #2847
    static dadosTelaInicio + #320, #347
    static dadosTelaInicio + #321, #2847
    static dadosTelaInicio + #322, #348
    static dadosTelaInicio + #323, #2847
    static dadosTelaInicio + #324, #349
    static dadosTelaInicio + #325, #3103
    static dadosTelaInicio + #326, #350
    static dadosTelaInicio + #327, #2847
    static dadosTelaInicio + #328, #351
    static dadosTelaInicio + #329, #3103
    static dadosTelaInicio + #330, #352
    static dadosTelaInicio + #331, #2847
    static dadosTelaInicio + #332, #353
    static dadosTelaInicio + #333, #3103
    static dadosTelaInicio + #334, #354
    static dadosTelaInicio + #335, #2847
    static dadosTelaInicio + #336, #355
    static dadosTelaInicio + #337, #3103
    static dadosTelaInicio + #338, #356
    static dadosTelaInicio + #339, #3103
    static dadosTelaInicio + #340, #363
    static dadosTelaInicio + #341, #3103
    static dadosTelaInicio + #342, #364
    static dadosTelaInicio + #343, #3103
    static dadosTelaInicio + #344, #365
    static dadosTelaInicio + #345, #2847
    static dadosTelaInicio + #346, #366
    static dadosTelaInicio + #347, #3103
    static dadosTelaInicio + #348, #367
    static dadosTelaInicio + #349, #3103
    static dadosTelaInicio + #350, #368
    static dadosTelaInicio + #351, #3103
    static dadosTelaInicio + #352, #369
    static dadosTelaInicio + #353, #3103
    static dadosTelaInicio + #354, #370
    static dadosTelaInicio + #355, #2847
    static dadosTelaInicio + #356, #371
    static dadosTelaInicio + #357, #3103
    static dadosTelaInicio + #358, #372
    static dadosTelaInicio + #359, #2847
    static dadosTelaInicio + #360, #373
    static dadosTelaInicio + #361, #3103
    static dadosTelaInicio + #362, #374
    static dadosTelaInicio + #363, #2847
    static dadosTelaInicio + #364, #375
    static dadosTelaInicio + #365, #2847
    static dadosTelaInicio + #366, #376
    static dadosTelaInicio + #367, #3103
    static dadosTelaInicio + #368, #377
    static dadosTelaInicio + #369, #3103
    static dadosTelaInicio + #370, #378
    static dadosTelaInicio + #371, #3103
    static dadosTelaInicio + #372, #379
    static dadosTelaInicio + #373, #3103
    static dadosTelaInicio + #374, #380
    static dadosTelaInicio + #375, #2847
    static dadosTelaInicio + #376, #381
    static dadosTelaInicio + #377, #3103
    static dadosTelaInicio + #378, #382
    static dadosTelaInicio + #379, #2847
    static dadosTelaInicio + #380, #383
    static dadosTelaInicio + #381, #3103
    static dadosTelaInicio + #382, #384
    static dadosTelaInicio + #383, #2847
    static dadosTelaInicio + #384, #385
    static dadosTelaInicio + #385, #3103
    static dadosTelaInicio + #386, #386
    static dadosTelaInicio + #387, #2847
    static dadosTelaInicio + #388, #387
    static dadosTelaInicio + #389, #3103
    static dadosTelaInicio + #390, #388
    static dadosTelaInicio + #391, #2847
    static dadosTelaInicio + #392, #389
    static dadosTelaInicio + #393, #3103
    static dadosTelaInicio + #394, #390
    static dadosTelaInicio + #395, #2847
    static dadosTelaInicio + #396, #391
    static dadosTelaInicio + #397, #3103
    static dadosTelaInicio + #398, #392
    static dadosTelaInicio + #399, #3103
    static dadosTelaInicio + #400, #393
    static dadosTelaInicio + #401, #2847
    static dadosTelaInicio + #402, #394
    static dadosTelaInicio + #403, #2847
    static dadosTelaInicio + #404, #395
    static dadosTelaInicio + #405, #3103
    static dadosTelaInicio + #406, #396
    static dadosTelaInicio + #407, #3103
    static dadosTelaInicio + #408, #403
    static dadosTelaInicio + #409, #3103
    static dadosTelaInicio + #410, #404
    static dadosTelaInicio + #411, #3103
    static dadosTelaInicio + #412, #405
    static dadosTelaInicio + #413, #2847
    static dadosTelaInicio + #414, #406
    static dadosTelaInicio + #415, #3103
    static dadosTelaInicio + #416, #407
    static dadosTelaInicio + #417, #3103
    static dadosTelaInicio + #418, #408
    static dadosTelaInicio + #419, #3103
    static dadosTelaInicio + #420, #409
    static dadosTelaInicio + #421, #3103
    static dadosTelaInicio + #422, #410
    static dadosTelaInicio + #423, #2847
    static dadosTelaInicio + #424, #411
    static dadosTelaInicio + #425, #3103
    static dadosTelaInicio + #426, #412
    static dadosTelaInicio + #427, #2847
    static dadosTelaInicio + #428, #413
    static dadosTelaInicio + #429, #3103
    static dadosTelaInicio + #430, #414
    static dadosTelaInicio + #431, #2847
    static dadosTelaInicio + #432, #415
    static dadosTelaInicio + #433, #2847
    static dadosTelaInicio + #434, #416
    static dadosTelaInicio + #435, #2847
    static dadosTelaInicio + #436, #417
    static dadosTelaInicio + #437, #3103
    static dadosTelaInicio + #438, #418
    static dadosTelaInicio + #439, #3103
    static dadosTelaInicio + #440, #419
    static dadosTelaInicio + #441, #3103
    static dadosTelaInicio + #442, #420
    static dadosTelaInicio + #443, #2847
    static dadosTelaInicio + #444, #421
    static dadosTelaInicio + #445, #3103
    static dadosTelaInicio + #446, #422
    static dadosTelaInicio + #447, #2847
    static dadosTelaInicio + #448, #423
    static dadosTelaInicio + #449, #3103
    static dadosTelaInicio + #450, #424
    static dadosTelaInicio + #451, #2847
    static dadosTelaInicio + #452, #425
    static dadosTelaInicio + #453, #3103
    static dadosTelaInicio + #454, #426
    static dadosTelaInicio + #455, #2847
    static dadosTelaInicio + #456, #427
    static dadosTelaInicio + #457, #3103
    static dadosTelaInicio + #458, #428
    static dadosTelaInicio + #459, #2847
    static dadosTelaInicio + #460, #429
    static dadosTelaInicio + #461, #3103
    static dadosTelaInicio + #462, #430
    static dadosTelaInicio + #463, #2847
    static dadosTelaInicio + #464, #431
    static dadosTelaInicio + #465, #3103
    static dadosTelaInicio + #466, #432
    static dadosTelaInicio + #467, #3103
    static dadosTelaInicio + #468, #433
    static dadosTelaInicio + #469, #2847
    static dadosTelaInicio + #470, #434
    static dadosTelaInicio + #471, #2847
    static dadosTelaInicio + #472, #435
    static dadosTelaInicio + #473, #3103
    static dadosTelaInicio + #474, #436
    static dadosTelaInicio + #475, #3103
    static dadosTelaInicio + #476, #443
    static dadosTelaInicio + #477, #3103
    static dadosTelaInicio + #478, #444
    static dadosTelaInicio + #479, #3103
    static dadosTelaInicio + #480, #445
    static dadosTelaInicio + #481, #2847
    static dadosTelaInicio + #482, #446
    static dadosTelaInicio + #483, #3103
    static dadosTelaInicio + #484, #447
    static dadosTelaInicio + #485, #3103
    static dadosTelaInicio + #486, #448
    static dadosTelaInicio + #487, #3103
    static dadosTelaInicio + #488, #449
    static dadosTelaInicio + #489, #3103
    static dadosTelaInicio + #490, #450
    static dadosTelaInicio + #491, #2847
    static dadosTelaInicio + #492, #451
    static dadosTelaInicio + #493, #3103
    static dadosTelaInicio + #494, #452
    static dadosTelaInicio + #495, #2847
    static dadosTelaInicio + #496, #453
    static dadosTelaInicio + #497, #3103
    static dadosTelaInicio + #498, #454
    static dadosTelaInicio + #499, #3103
    static dadosTelaInicio + #500, #455
    static dadosTelaInicio + #501, #2847
    static dadosTelaInicio + #502, #456
    static dadosTelaInicio + #503, #2847
    static dadosTelaInicio + #504, #457
    static dadosTelaInicio + #505, #2847
    static dadosTelaInicio + #506, #458
    static dadosTelaInicio + #507, #3103
    static dadosTelaInicio + #508, #459
    static dadosTelaInicio + #509, #3103
    static dadosTelaInicio + #510, #460
    static dadosTelaInicio + #511, #2847
    static dadosTelaInicio + #512, #461
    static dadosTelaInicio + #513, #3103
    static dadosTelaInicio + #514, #462
    static dadosTelaInicio + #515, #2847
    static dadosTelaInicio + #516, #463
    static dadosTelaInicio + #517, #3103
    static dadosTelaInicio + #518, #464
    static dadosTelaInicio + #519, #2847
    static dadosTelaInicio + #520, #465
    static dadosTelaInicio + #521, #3103
    static dadosTelaInicio + #522, #466
    static dadosTelaInicio + #523, #2847
    static dadosTelaInicio + #524, #467
    static dadosTelaInicio + #525, #3103
    static dadosTelaInicio + #526, #468
    static dadosTelaInicio + #527, #2847
    static dadosTelaInicio + #528, #469
    static dadosTelaInicio + #529, #3103
    static dadosTelaInicio + #530, #470
    static dadosTelaInicio + #531, #2847
    static dadosTelaInicio + #532, #471
    static dadosTelaInicio + #533, #3103
    static dadosTelaInicio + #534, #472
    static dadosTelaInicio + #535, #3103
    static dadosTelaInicio + #536, #473
    static dadosTelaInicio + #537, #3103
    static dadosTelaInicio + #538, #474
    static dadosTelaInicio + #539, #2847
    static dadosTelaInicio + #540, #475
    static dadosTelaInicio + #541, #3103
    static dadosTelaInicio + #542, #476
    static dadosTelaInicio + #543, #3103
    static dadosTelaInicio + #544, #483
    static dadosTelaInicio + #545, #3103
    static dadosTelaInicio + #546, #484
    static dadosTelaInicio + #547, #3103
    static dadosTelaInicio + #548, #485
    static dadosTelaInicio + #549, #3103
    static dadosTelaInicio + #550, #486
    static dadosTelaInicio + #551, #3103
    static dadosTelaInicio + #552, #487
    static dadosTelaInicio + #553, #3103
    static dadosTelaInicio + #554, #488
    static dadosTelaInicio + #555, #3103
    static dadosTelaInicio + #556, #489
    static dadosTelaInicio + #557, #3103
    static dadosTelaInicio + #558, #490
    static dadosTelaInicio + #559, #3103
    static dadosTelaInicio + #560, #491
    static dadosTelaInicio + #561, #3103
    static dadosTelaInicio + #562, #492
    static dadosTelaInicio + #563, #3103
    static dadosTelaInicio + #564, #493
    static dadosTelaInicio + #565, #3103
    static dadosTelaInicio + #566, #494
    static dadosTelaInicio + #567, #3103
    static dadosTelaInicio + #568, #495
    static dadosTelaInicio + #569, #3103
    static dadosTelaInicio + #570, #496
    static dadosTelaInicio + #571, #3103
    static dadosTelaInicio + #572, #497
    static dadosTelaInicio + #573, #3103
    static dadosTelaInicio + #574, #498
    static dadosTelaInicio + #575, #3103
    static dadosTelaInicio + #576, #499
    static dadosTelaInicio + #577, #3103
    static dadosTelaInicio + #578, #500
    static dadosTelaInicio + #579, #3103
    static dadosTelaInicio + #580, #501
    static dadosTelaInicio + #581, #3103
    static dadosTelaInicio + #582, #502
    static dadosTelaInicio + #583, #3103
    static dadosTelaInicio + #584, #503
    static dadosTelaInicio + #585, #3103
    static dadosTelaInicio + #586, #504
    static dadosTelaInicio + #587, #3103
    static dadosTelaInicio + #588, #505
    static dadosTelaInicio + #589, #3103
    static dadosTelaInicio + #590, #506
    static dadosTelaInicio + #591, #3103
    static dadosTelaInicio + #592, #507
    static dadosTelaInicio + #593, #3103
    static dadosTelaInicio + #594, #508
    static dadosTelaInicio + #595, #3103
    static dadosTelaInicio + #596, #509
    static dadosTelaInicio + #597, #3103
    static dadosTelaInicio + #598, #510
    static dadosTelaInicio + #599, #3103
    static dadosTelaInicio + #600, #511
    static dadosTelaInicio + #601, #3103
    static dadosTelaInicio + #602, #512
    static dadosTelaInicio + #603, #3103
    static dadosTelaInicio + #604, #513
    static dadosTelaInicio + #605, #3103
    static dadosTelaInicio + #606, #514
    static dadosTelaInicio + #607, #3103
    static dadosTelaInicio + #608, #515
    static dadosTelaInicio + #609, #3103
    static dadosTelaInicio + #610, #516
    static dadosTelaInicio + #611, #3103
    static dadosTelaInicio + #612, #525
    static dadosTelaInicio + #613, #2816
    static dadosTelaInicio + #614, #526
    static dadosTelaInicio + #615, #2816
    static dadosTelaInicio + #616, #527
    static dadosTelaInicio + #617, #2816
    static dadosTelaInicio + #618, #528
    static dadosTelaInicio + #619, #2816
    static dadosTelaInicio + #620, #548
    static dadosTelaInicio + #621, #2816
    static dadosTelaInicio + #622, #549
    static dadosTelaInicio + #623, #2816
    static dadosTelaInicio + #624, #550
    static dadosTelaInicio + #625, #2816
    static dadosTelaInicio + #626, #553
    static dadosTelaInicio + #627, #3072
    static dadosTelaInicio + #628, #554
    static dadosTelaInicio + #629, #3072
    static dadosTelaInicio + #630, #555
    static dadosTelaInicio + #631, #3072
    static dadosTelaInicio + #632, #556
    static dadosTelaInicio + #633, #3072
    static dadosTelaInicio + #634, #557
    static dadosTelaInicio + #635, #3072
    static dadosTelaInicio + #636, #564
    static dadosTelaInicio + #637, #2816
    static dadosTelaInicio + #638, #565
    static dadosTelaInicio + #639, #2847
    static dadosTelaInicio + #640, #566
    static dadosTelaInicio + #641, #2847
    static dadosTelaInicio + #642, #567
    static dadosTelaInicio + #643, #2847
    static dadosTelaInicio + #644, #568
    static dadosTelaInicio + #645, #2847
    static dadosTelaInicio + #646, #569
    static dadosTelaInicio + #647, #2847
    static dadosTelaInicio + #648, #570
    static dadosTelaInicio + #649, #2816
    static dadosTelaInicio + #650, #578
    static dadosTelaInicio + #651, #2335
    static dadosTelaInicio + #652, #579
    static dadosTelaInicio + #653, #2335
    static dadosTelaInicio + #654, #580
    static dadosTelaInicio + #655, #2335
    static dadosTelaInicio + #656, #581
    static dadosTelaInicio + #657, #2335
    static dadosTelaInicio + #658, #586
    static dadosTelaInicio + #659, #2816
    static dadosTelaInicio + #660, #587
    static dadosTelaInicio + #661, #2816
    static dadosTelaInicio + #662, #588
    static dadosTelaInicio + #663, #2816
    static dadosTelaInicio + #664, #589
    static dadosTelaInicio + #665, #2816
    static dadosTelaInicio + #666, #590
    static dadosTelaInicio + #667, #3359
    static dadosTelaInicio + #668, #591
    static dadosTelaInicio + #669, #3359
    static dadosTelaInicio + #670, #592
    static dadosTelaInicio + #671, #3359
    static dadosTelaInicio + #672, #593
    static dadosTelaInicio + #673, #3359
    static dadosTelaInicio + #674, #603
    static dadosTelaInicio + #675, #2816
    static dadosTelaInicio + #676, #604
    static dadosTelaInicio + #677, #2847
    static dadosTelaInicio + #678, #605
    static dadosTelaInicio + #679, #2847
    static dadosTelaInicio + #680, #606
    static dadosTelaInicio + #681, #2847
    static dadosTelaInicio + #682, #607
    static dadosTelaInicio + #683, #2847
    static dadosTelaInicio + #684, #608
    static dadosTelaInicio + #685, #2847
    static dadosTelaInicio + #686, #609
    static dadosTelaInicio + #687, #2847
    static dadosTelaInicio + #688, #610
    static dadosTelaInicio + #689, #2847
    static dadosTelaInicio + #690, #611
    static dadosTelaInicio + #691, #2816
    static dadosTelaInicio + #692, #616
    static dadosTelaInicio + #693, #2816
    static dadosTelaInicio + #694, #617
    static dadosTelaInicio + #695, #2335
    static dadosTelaInicio + #696, #618
    static dadosTelaInicio + #697, #2335
    static dadosTelaInicio + #698, #619
    static dadosTelaInicio + #699, #2335
    static dadosTelaInicio + #700, #620
    static dadosTelaInicio + #701, #2335
    static dadosTelaInicio + #702, #621
    static dadosTelaInicio + #703, #2335
    static dadosTelaInicio + #704, #622
    static dadosTelaInicio + #705, #2335
    static dadosTelaInicio + #706, #624
    static dadosTelaInicio + #707, #2816
    static dadosTelaInicio + #708, #625
    static dadosTelaInicio + #709, #2816
    static dadosTelaInicio + #710, #626
    static dadosTelaInicio + #711, #2816
    static dadosTelaInicio + #712, #627
    static dadosTelaInicio + #713, #2816
    static dadosTelaInicio + #714, #629
    static dadosTelaInicio + #715, #3359
    static dadosTelaInicio + #716, #630
    static dadosTelaInicio + #717, #3359
    static dadosTelaInicio + #718, #631
    static dadosTelaInicio + #719, #3359
    static dadosTelaInicio + #720, #632
    static dadosTelaInicio + #721, #3359
    static dadosTelaInicio + #722, #633
    static dadosTelaInicio + #723, #3359
    static dadosTelaInicio + #724, #634
    static dadosTelaInicio + #725, #3359
    static dadosTelaInicio + #726, #643
    static dadosTelaInicio + #727, #2847
    static dadosTelaInicio + #728, #644
    static dadosTelaInicio + #729, #2847
    static dadosTelaInicio + #730, #645
    static dadosTelaInicio + #731, #2847
    static dadosTelaInicio + #732, #646
    static dadosTelaInicio + #733, #2847
    static dadosTelaInicio + #734, #647
    static dadosTelaInicio + #735, #2847
    static dadosTelaInicio + #736, #648
    static dadosTelaInicio + #737, #2847
    static dadosTelaInicio + #738, #649
    static dadosTelaInicio + #739, #2847
    static dadosTelaInicio + #740, #650
    static dadosTelaInicio + #741, #2847
    static dadosTelaInicio + #742, #651
    static dadosTelaInicio + #743, #2847
    static dadosTelaInicio + #744, #652
    static dadosTelaInicio + #745, #2816
    static dadosTelaInicio + #746, #653
    static dadosTelaInicio + #747, #2816
    static dadosTelaInicio + #748, #654
    static dadosTelaInicio + #749, #2816
    static dadosTelaInicio + #750, #656
    static dadosTelaInicio + #751, #2335
    static dadosTelaInicio + #752, #657
    static dadosTelaInicio + #753, #3103
    static dadosTelaInicio + #754, #658
    static dadosTelaInicio + #755, #31
    static dadosTelaInicio + #756, #659
    static dadosTelaInicio + #757, #2335
    static dadosTelaInicio + #758, #660
    static dadosTelaInicio + #759, #2335
    static dadosTelaInicio + #760, #661
    static dadosTelaInicio + #761, #3103
    static dadosTelaInicio + #762, #662
    static dadosTelaInicio + #763, #31
    static dadosTelaInicio + #764, #663
    static dadosTelaInicio + #765, #2335
    static dadosTelaInicio + #766, #664
    static dadosTelaInicio + #767, #2816
    static dadosTelaInicio + #768, #665
    static dadosTelaInicio + #769, #2816
    static dadosTelaInicio + #770, #666
    static dadosTelaInicio + #771, #2816
    static dadosTelaInicio + #772, #668
    static dadosTelaInicio + #773, #3359
    static dadosTelaInicio + #774, #669
    static dadosTelaInicio + #775, #3103
    static dadosTelaInicio + #776, #670
    static dadosTelaInicio + #777, #31
    static dadosTelaInicio + #778, #671
    static dadosTelaInicio + #779, #3359
    static dadosTelaInicio + #780, #672
    static dadosTelaInicio + #781, #3359
    static dadosTelaInicio + #782, #673
    static dadosTelaInicio + #783, #3103
    static dadosTelaInicio + #784, #674
    static dadosTelaInicio + #785, #31
    static dadosTelaInicio + #786, #675
    static dadosTelaInicio + #787, #3359
    static dadosTelaInicio + #788, #683
    static dadosTelaInicio + #789, #2816
    static dadosTelaInicio + #790, #684
    static dadosTelaInicio + #791, #2816
    static dadosTelaInicio + #792, #685
    static dadosTelaInicio + #793, #2816
    static dadosTelaInicio + #794, #686
    static dadosTelaInicio + #795, #2816
    static dadosTelaInicio + #796, #687
    static dadosTelaInicio + #797, #2847
    static dadosTelaInicio + #798, #688
    static dadosTelaInicio + #799, #2847
    static dadosTelaInicio + #800, #689
    static dadosTelaInicio + #801, #2847
    static dadosTelaInicio + #802, #690
    static dadosTelaInicio + #803, #2847
    static dadosTelaInicio + #804, #691
    static dadosTelaInicio + #805, #2847
    static dadosTelaInicio + #806, #692
    static dadosTelaInicio + #807, #2816
    static dadosTelaInicio + #808, #693
    static dadosTelaInicio + #809, #2816
    static dadosTelaInicio + #810, #694
    static dadosTelaInicio + #811, #2816
    static dadosTelaInicio + #812, #695
    static dadosTelaInicio + #813, #2816
    static dadosTelaInicio + #814, #696
    static dadosTelaInicio + #815, #2335
    static dadosTelaInicio + #816, #697
    static dadosTelaInicio + #817, #3103
    static dadosTelaInicio + #818, #698
    static dadosTelaInicio + #819, #31
    static dadosTelaInicio + #820, #699
    static dadosTelaInicio + #821, #2335
    static dadosTelaInicio + #822, #700
    static dadosTelaInicio + #823, #2335
    static dadosTelaInicio + #824, #701
    static dadosTelaInicio + #825, #3103
    static dadosTelaInicio + #826, #702
    static dadosTelaInicio + #827, #31
    static dadosTelaInicio + #828, #703
    static dadosTelaInicio + #829, #2335
    static dadosTelaInicio + #830, #704
    static dadosTelaInicio + #831, #2816
    static dadosTelaInicio + #832, #705
    static dadosTelaInicio + #833, #2816
    static dadosTelaInicio + #834, #706
    static dadosTelaInicio + #835, #2816
    static dadosTelaInicio + #836, #708
    static dadosTelaInicio + #837, #3359
    static dadosTelaInicio + #838, #709
    static dadosTelaInicio + #839, #3103
    static dadosTelaInicio + #840, #710
    static dadosTelaInicio + #841, #31
    static dadosTelaInicio + #842, #711
    static dadosTelaInicio + #843, #3359
    static dadosTelaInicio + #844, #712
    static dadosTelaInicio + #845, #3359
    static dadosTelaInicio + #846, #713
    static dadosTelaInicio + #847, #3103
    static dadosTelaInicio + #848, #714
    static dadosTelaInicio + #849, #31
    static dadosTelaInicio + #850, #715
    static dadosTelaInicio + #851, #3359
    static dadosTelaInicio + #852, #723
    static dadosTelaInicio + #853, #2816
    static dadosTelaInicio + #854, #724
    static dadosTelaInicio + #855, #2816
    static dadosTelaInicio + #856, #725
    static dadosTelaInicio + #857, #2816
    static dadosTelaInicio + #858, #726
    static dadosTelaInicio + #859, #2816
    static dadosTelaInicio + #860, #727
    static dadosTelaInicio + #861, #2816
    static dadosTelaInicio + #862, #728
    static dadosTelaInicio + #863, #2816
    static dadosTelaInicio + #864, #729
    static dadosTelaInicio + #865, #2847
    static dadosTelaInicio + #866, #730
    static dadosTelaInicio + #867, #2847
    static dadosTelaInicio + #868, #731
    static dadosTelaInicio + #869, #2847
    static dadosTelaInicio + #870, #732
    static dadosTelaInicio + #871, #2816
    static dadosTelaInicio + #872, #733
    static dadosTelaInicio + #873, #2816
    static dadosTelaInicio + #874, #734
    static dadosTelaInicio + #875, #2816
    static dadosTelaInicio + #876, #735
    static dadosTelaInicio + #877, #2816
    static dadosTelaInicio + #878, #736
    static dadosTelaInicio + #879, #2335
    static dadosTelaInicio + #880, #737
    static dadosTelaInicio + #881, #31
    static dadosTelaInicio + #882, #738
    static dadosTelaInicio + #883, #31
    static dadosTelaInicio + #884, #739
    static dadosTelaInicio + #885, #2335
    static dadosTelaInicio + #886, #740
    static dadosTelaInicio + #887, #2335
    static dadosTelaInicio + #888, #741
    static dadosTelaInicio + #889, #31
    static dadosTelaInicio + #890, #742
    static dadosTelaInicio + #891, #31
    static dadosTelaInicio + #892, #743
    static dadosTelaInicio + #893, #2335
    static dadosTelaInicio + #894, #744
    static dadosTelaInicio + #895, #2816
    static dadosTelaInicio + #896, #745
    static dadosTelaInicio + #897, #2816
    static dadosTelaInicio + #898, #748
    static dadosTelaInicio + #899, #3359
    static dadosTelaInicio + #900, #749
    static dadosTelaInicio + #901, #31
    static dadosTelaInicio + #902, #750
    static dadosTelaInicio + #903, #31
    static dadosTelaInicio + #904, #751
    static dadosTelaInicio + #905, #3359
    static dadosTelaInicio + #906, #752
    static dadosTelaInicio + #907, #3359
    static dadosTelaInicio + #908, #753
    static dadosTelaInicio + #909, #31
    static dadosTelaInicio + #910, #754
    static dadosTelaInicio + #911, #31
    static dadosTelaInicio + #912, #755
    static dadosTelaInicio + #913, #3359
    static dadosTelaInicio + #914, #763
    static dadosTelaInicio + #915, #2816
    static dadosTelaInicio + #916, #764
    static dadosTelaInicio + #917, #2816
    static dadosTelaInicio + #918, #765
    static dadosTelaInicio + #919, #2816
    static dadosTelaInicio + #920, #766
    static dadosTelaInicio + #921, #2816
    static dadosTelaInicio + #922, #767
    static dadosTelaInicio + #923, #2847
    static dadosTelaInicio + #924, #768
    static dadosTelaInicio + #925, #2847
    static dadosTelaInicio + #926, #769
    static dadosTelaInicio + #927, #2847
    static dadosTelaInicio + #928, #770
    static dadosTelaInicio + #929, #2847
    static dadosTelaInicio + #930, #771
    static dadosTelaInicio + #931, #2847
    static dadosTelaInicio + #932, #772
    static dadosTelaInicio + #933, #2816
    static dadosTelaInicio + #934, #773
    static dadosTelaInicio + #935, #2816
    static dadosTelaInicio + #936, #775
    static dadosTelaInicio + #937, #2816
    static dadosTelaInicio + #938, #776
    static dadosTelaInicio + #939, #2335
    static dadosTelaInicio + #940, #777
    static dadosTelaInicio + #941, #2335
    static dadosTelaInicio + #942, #778
    static dadosTelaInicio + #943, #2335
    static dadosTelaInicio + #944, #779
    static dadosTelaInicio + #945, #2335
    static dadosTelaInicio + #946, #780
    static dadosTelaInicio + #947, #2335
    static dadosTelaInicio + #948, #781
    static dadosTelaInicio + #949, #2335
    static dadosTelaInicio + #950, #782
    static dadosTelaInicio + #951, #2335
    static dadosTelaInicio + #952, #783
    static dadosTelaInicio + #953, #2335
    static dadosTelaInicio + #954, #784
    static dadosTelaInicio + #955, #2816
    static dadosTelaInicio + #956, #785
    static dadosTelaInicio + #957, #2816
    static dadosTelaInicio + #958, #788
    static dadosTelaInicio + #959, #3359
    static dadosTelaInicio + #960, #789
    static dadosTelaInicio + #961, #3359
    static dadosTelaInicio + #962, #790
    static dadosTelaInicio + #963, #3359
    static dadosTelaInicio + #964, #791
    static dadosTelaInicio + #965, #3359
    static dadosTelaInicio + #966, #792
    static dadosTelaInicio + #967, #3359
    static dadosTelaInicio + #968, #793
    static dadosTelaInicio + #969, #3359
    static dadosTelaInicio + #970, #794
    static dadosTelaInicio + #971, #3359
    static dadosTelaInicio + #972, #795
    static dadosTelaInicio + #973, #3359
    static dadosTelaInicio + #974, #803
    static dadosTelaInicio + #975, #2847
    static dadosTelaInicio + #976, #804
    static dadosTelaInicio + #977, #2847
    static dadosTelaInicio + #978, #805
    static dadosTelaInicio + #979, #2847
    static dadosTelaInicio + #980, #806
    static dadosTelaInicio + #981, #2847
    static dadosTelaInicio + #982, #807
    static dadosTelaInicio + #983, #2847
    static dadosTelaInicio + #984, #808
    static dadosTelaInicio + #985, #2847
    static dadosTelaInicio + #986, #809
    static dadosTelaInicio + #987, #2847
    static dadosTelaInicio + #988, #810
    static dadosTelaInicio + #989, #2847
    static dadosTelaInicio + #990, #811
    static dadosTelaInicio + #991, #2847
    static dadosTelaInicio + #992, #812
    static dadosTelaInicio + #993, #2816
    static dadosTelaInicio + #994, #813
    static dadosTelaInicio + #995, #2816
    static dadosTelaInicio + #996, #815
    static dadosTelaInicio + #997, #2304
    static dadosTelaInicio + #998, #816
    static dadosTelaInicio + #999, #2335
    static dadosTelaInicio + #1000, #817
    static dadosTelaInicio + #1001, #2335
    static dadosTelaInicio + #1002, #818
    static dadosTelaInicio + #1003, #2335
    static dadosTelaInicio + #1004, #819
    static dadosTelaInicio + #1005, #2335
    static dadosTelaInicio + #1006, #820
    static dadosTelaInicio + #1007, #2335
    static dadosTelaInicio + #1008, #821
    static dadosTelaInicio + #1009, #2335
    static dadosTelaInicio + #1010, #822
    static dadosTelaInicio + #1011, #2335
    static dadosTelaInicio + #1012, #823
    static dadosTelaInicio + #1013, #2335
    static dadosTelaInicio + #1014, #824
    static dadosTelaInicio + #1015, #2816
    static dadosTelaInicio + #1016, #828
    static dadosTelaInicio + #1017, #3359
    static dadosTelaInicio + #1018, #829
    static dadosTelaInicio + #1019, #3359
    static dadosTelaInicio + #1020, #830
    static dadosTelaInicio + #1021, #3359
    static dadosTelaInicio + #1022, #831
    static dadosTelaInicio + #1023, #3359
    static dadosTelaInicio + #1024, #832
    static dadosTelaInicio + #1025, #3359
    static dadosTelaInicio + #1026, #833
    static dadosTelaInicio + #1027, #3359
    static dadosTelaInicio + #1028, #834
    static dadosTelaInicio + #1029, #3359
    static dadosTelaInicio + #1030, #835
    static dadosTelaInicio + #1031, #3359
    static dadosTelaInicio + #1032, #843
    static dadosTelaInicio + #1033, #2816
    static dadosTelaInicio + #1034, #844
    static dadosTelaInicio + #1035, #2847
    static dadosTelaInicio + #1036, #845
    static dadosTelaInicio + #1037, #2847
    static dadosTelaInicio + #1038, #846
    static dadosTelaInicio + #1039, #2847
    static dadosTelaInicio + #1040, #847
    static dadosTelaInicio + #1041, #2847
    static dadosTelaInicio + #1042, #848
    static dadosTelaInicio + #1043, #2847
    static dadosTelaInicio + #1044, #849
    static dadosTelaInicio + #1045, #2847
    static dadosTelaInicio + #1046, #850
    static dadosTelaInicio + #1047, #2847
    static dadosTelaInicio + #1048, #851
    static dadosTelaInicio + #1049, #2816
    static dadosTelaInicio + #1050, #852
    static dadosTelaInicio + #1051, #2816
    static dadosTelaInicio + #1052, #855
    static dadosTelaInicio + #1053, #2304
    static dadosTelaInicio + #1054, #856
    static dadosTelaInicio + #1055, #2335
    static dadosTelaInicio + #1056, #857
    static dadosTelaInicio + #1057, #2335
    static dadosTelaInicio + #1058, #858
    static dadosTelaInicio + #1059, #2816
    static dadosTelaInicio + #1060, #859
    static dadosTelaInicio + #1061, #2335
    static dadosTelaInicio + #1062, #860
    static dadosTelaInicio + #1063, #2335
    static dadosTelaInicio + #1064, #861
    static dadosTelaInicio + #1065, #2816
    static dadosTelaInicio + #1066, #862
    static dadosTelaInicio + #1067, #2335
    static dadosTelaInicio + #1068, #863
    static dadosTelaInicio + #1069, #2335
    static dadosTelaInicio + #1070, #864
    static dadosTelaInicio + #1071, #2816
    static dadosTelaInicio + #1072, #865
    static dadosTelaInicio + #1073, #2816
    static dadosTelaInicio + #1074, #866
    static dadosTelaInicio + #1075, #2816
    static dadosTelaInicio + #1076, #867
    static dadosTelaInicio + #1077, #2816
    static dadosTelaInicio + #1078, #868
    static dadosTelaInicio + #1079, #3359
    static dadosTelaInicio + #1080, #869
    static dadosTelaInicio + #1081, #3359
    static dadosTelaInicio + #1082, #870
    static dadosTelaInicio + #1083, #2816
    static dadosTelaInicio + #1084, #871
    static dadosTelaInicio + #1085, #3359
    static dadosTelaInicio + #1086, #872
    static dadosTelaInicio + #1087, #3359
    static dadosTelaInicio + #1088, #873
    static dadosTelaInicio + #1089, #2816
    static dadosTelaInicio + #1090, #874
    static dadosTelaInicio + #1091, #3359
    static dadosTelaInicio + #1092, #875
    static dadosTelaInicio + #1093, #3359
    static dadosTelaInicio + #1094, #884
    static dadosTelaInicio + #1095, #2816
    static dadosTelaInicio + #1096, #885
    static dadosTelaInicio + #1097, #2847
    static dadosTelaInicio + #1098, #886
    static dadosTelaInicio + #1099, #2847
    static dadosTelaInicio + #1100, #887
    static dadosTelaInicio + #1101, #2847
    static dadosTelaInicio + #1102, #888
    static dadosTelaInicio + #1103, #2847
    static dadosTelaInicio + #1104, #889
    static dadosTelaInicio + #1105, #2847
    static dadosTelaInicio + #1106, #890
    static dadosTelaInicio + #1107, #2816
    static dadosTelaInicio + #1108, #895
    static dadosTelaInicio + #1109, #2304
    static dadosTelaInicio + #1110, #896
    static dadosTelaInicio + #1111, #2335
    static dadosTelaInicio + #1112, #898
    static dadosTelaInicio + #1113, #2816
    static dadosTelaInicio + #1114, #899
    static dadosTelaInicio + #1115, #2816
    static dadosTelaInicio + #1116, #900
    static dadosTelaInicio + #1117, #2335
    static dadosTelaInicio + #1118, #901
    static dadosTelaInicio + #1119, #2816
    static dadosTelaInicio + #1120, #903
    static dadosTelaInicio + #1121, #2335
    static dadosTelaInicio + #1122, #904
    static dadosTelaInicio + #1123, #2816
    static dadosTelaInicio + #1124, #905
    static dadosTelaInicio + #1125, #2816
    static dadosTelaInicio + #1126, #906
    static dadosTelaInicio + #1127, #2816
    static dadosTelaInicio + #1128, #907
    static dadosTelaInicio + #1129, #2816
    static dadosTelaInicio + #1130, #908
    static dadosTelaInicio + #1131, #3359
    static dadosTelaInicio + #1132, #909
    static dadosTelaInicio + #1133, #2816
    static dadosTelaInicio + #1134, #910
    static dadosTelaInicio + #1135, #2816
    static dadosTelaInicio + #1136, #911
    static dadosTelaInicio + #1137, #2816
    static dadosTelaInicio + #1138, #912
    static dadosTelaInicio + #1139, #3359
    static dadosTelaInicio + #1140, #913
    static dadosTelaInicio + #1141, #2816
    static dadosTelaInicio + #1142, #914
    static dadosTelaInicio + #1143, #2816
    static dadosTelaInicio + #1144, #915
    static dadosTelaInicio + #1145, #3359
    static dadosTelaInicio + #1146, #916
    static dadosTelaInicio + #1147, #2816
    static dadosTelaInicio + #1148, #923
    static dadosTelaInicio + #1149, #2816
    static dadosTelaInicio + #1150, #924
    static dadosTelaInicio + #1151, #2816
    static dadosTelaInicio + #1152, #925
    static dadosTelaInicio + #1153, #2816
    static dadosTelaInicio + #1154, #926
    static dadosTelaInicio + #1155, #2816
    static dadosTelaInicio + #1156, #927
    static dadosTelaInicio + #1157, #2816
    static dadosTelaInicio + #1158, #928
    static dadosTelaInicio + #1159, #2816
    static dadosTelaInicio + #1160, #929
    static dadosTelaInicio + #1161, #2816
    static dadosTelaInicio + #1162, #942
    static dadosTelaInicio + #1163, #2816
    static dadosTelaInicio + #1164, #944
    static dadosTelaInicio + #1165, #2816
    static dadosTelaInicio + #1166, #945
    static dadosTelaInicio + #1167, #2816
    static dadosTelaInicio + #1168, #946
    static dadosTelaInicio + #1169, #2816
    static dadosTelaInicio + #1170, #947
    static dadosTelaInicio + #1171, #2816
    static dadosTelaInicio + #1172, #949
    static dadosTelaInicio + #1173, #2816
    static dadosTelaInicio + #1174, #950
    static dadosTelaInicio + #1175, #2816
    static dadosTelaInicio + #1176, #951
    static dadosTelaInicio + #1177, #2816
    static dadosTelaInicio + #1178, #952
    static dadosTelaInicio + #1179, #2816
    static dadosTelaInicio + #1180, #953
    static dadosTelaInicio + #1181, #2816
    static dadosTelaInicio + #1182, #954
    static dadosTelaInicio + #1183, #2816
    static dadosTelaInicio + #1184, #955
    static dadosTelaInicio + #1185, #2816
    static dadosTelaInicio + #1186, #983
    static dadosTelaInicio + #1187, #2816
    static dadosTelaInicio + #1188, #984
    static dadosTelaInicio + #1189, #2816
    static dadosTelaInicio + #1190, #985
    static dadosTelaInicio + #1191, #2816
    static dadosTelaInicio + #1192, #986
    static dadosTelaInicio + #1193, #2816
    static dadosTelaInicio + #1194, #987
    static dadosTelaInicio + #1195, #2816
    static dadosTelaInicio + #1196, #988
    static dadosTelaInicio + #1197, #2816
    static dadosTelaInicio + #1198, #989
    static dadosTelaInicio + #1199, #2816
    static dadosTelaInicio + #1200, #1003
    static dadosTelaInicio + #1201, #87
    static dadosTelaInicio + #1202, #1004
    static dadosTelaInicio + #1203, #65
    static dadosTelaInicio + #1204, #1005
    static dadosTelaInicio + #1205, #83
    static dadosTelaInicio + #1206, #1006
    static dadosTelaInicio + #1207, #68
    static dadosTelaInicio + #1208, #1007
    static dadosTelaInicio + #1209, #45
    static dadosTelaInicio + #1210, #1008
    static dadosTelaInicio + #1211, #77
    static dadosTelaInicio + #1212, #1009
    static dadosTelaInicio + #1213, #79
    static dadosTelaInicio + #1214, #1010
    static dadosTelaInicio + #1215, #86
    static dadosTelaInicio + #1216, #1011
    static dadosTelaInicio + #1217, #69
    static dadosTelaInicio + #1218, #1012
    static dadosTelaInicio + #1219, #82
    static dadosTelaInicio + #1220, #1013
    static dadosTelaInicio + #1221, #2304
    static dadosTelaInicio + #1222, #1014
    static dadosTelaInicio + #1223, #2304
    static dadosTelaInicio + #1224, #1015
    static dadosTelaInicio + #1225, #80
    static dadosTelaInicio + #1226, #1016
    static dadosTelaInicio + #1227, #45
    static dadosTelaInicio + #1228, #1017
    static dadosTelaInicio + #1229, #80
    static dadosTelaInicio + #1230, #1018
    static dadosTelaInicio + #1231, #65
    static dadosTelaInicio + #1232, #1019
    static dadosTelaInicio + #1233, #85
    static dadosTelaInicio + #1234, #1020
    static dadosTelaInicio + #1235, #83
    static dadosTelaInicio + #1236, #1021
    static dadosTelaInicio + #1237, #65
    static dadosTelaInicio + #1238, #1022
    static dadosTelaInicio + #1239, #82
    static dadosTelaInicio + #1240, #1023
    static dadosTelaInicio + #1241, #2304
    static dadosTelaInicio + #1242, #1024
    static dadosTelaInicio + #1243, #2304
    static dadosTelaInicio + #1244, #1025
    static dadosTelaInicio + #1245, #82
    static dadosTelaInicio + #1246, #1026
    static dadosTelaInicio + #1247, #45
    static dadosTelaInicio + #1248, #1027
    static dadosTelaInicio + #1249, #82
    static dadosTelaInicio + #1250, #1028
    static dadosTelaInicio + #1251, #69
    static dadosTelaInicio + #1252, #1029
    static dadosTelaInicio + #1253, #73
    static dadosTelaInicio + #1254, #1030
    static dadosTelaInicio + #1255, #78
    static dadosTelaInicio + #1256, #1031
    static dadosTelaInicio + #1257, #73
    static dadosTelaInicio + #1258, #1032
    static dadosTelaInicio + #1259, #67
    static dadosTelaInicio + #1260, #1033
    static dadosTelaInicio + #1261, #73
    static dadosTelaInicio + #1262, #1034
    static dadosTelaInicio + #1263, #65
    static dadosTelaInicio + #1264, #1035
    static dadosTelaInicio + #1265, #82
    static dadosTelaInicio + #1266, #1036
    static dadosTelaInicio + #1267, #2304
    static dadosTelaInicio + #1268, #1037
    static dadosTelaInicio + #1269, #2304
    static dadosTelaInicio + #1270, #1038
    static dadosTelaInicio + #1271, #2304
    static dadosTelaInicio + #1272, #1039
    static dadosTelaInicio + #1273, #2304
    static dadosTelaInicio + #1274, #1069
    static dadosTelaInicio + #1275, #2304
    static dadosTelaInicio + #1276, #1070
    static dadosTelaInicio + #1277, #2304
    static dadosTelaInicio + #1278, #1071
    static dadosTelaInicio + #1279, #2304
    static dadosTelaInicio + #1280, #1072
    static dadosTelaInicio + #1281, #2304
    static dadosTelaInicio + #1282, #1073
    static dadosTelaInicio + #1283, #2304
    static dadosTelaInicio + #1284, #1074
    static dadosTelaInicio + #1285, #2304
    static dadosTelaInicio + #1286, #1075
    static dadosTelaInicio + #1287, #2304
    static dadosTelaInicio + #1288, #1091
    static dadosTelaInicio + #1289, #0
    static dadosTelaInicio + #1290, #1099
    static dadosTelaInicio + #1291, #0
    static dadosTelaInicio + #1292, #1129
    static dadosTelaInicio + #1293, #2817
    static dadosTelaInicio + #1294, #1130
    static dadosTelaInicio + #1295, #69
    static dadosTelaInicio + #1296, #1131
    static dadosTelaInicio + #1297, #83
    static dadosTelaInicio + #1298, #1132
    static dadosTelaInicio + #1299, #80
    static dadosTelaInicio + #1300, #1133
    static dadosTelaInicio + #1301, #65
    static dadosTelaInicio + #1302, #1134
    static dadosTelaInicio + #1303, #11
    static dadosTelaInicio + #1304, #1135
    static dadosTelaInicio + #1305, #79
    static dadosTelaInicio + #1306, #1136
    static dadosTelaInicio + #1307, #512
    static dadosTelaInicio + #1308, #1137
    static dadosTelaInicio + #1309, #80
    static dadosTelaInicio + #1310, #1138
    static dadosTelaInicio + #1311, #65
    static dadosTelaInicio + #1312, #1139
    static dadosTelaInicio + #1313, #82
    static dadosTelaInicio + #1314, #1140
    static dadosTelaInicio + #1315, #65
    static dadosTelaInicio + #1316, #1141
    static dadosTelaInicio + #1317, #512
    static dadosTelaInicio + #1318, #1142
    static dadosTelaInicio + #1319, #73
    static dadosTelaInicio + #1320, #1143
    static dadosTelaInicio + #1321, #78
    static dadosTelaInicio + #1322, #1144
    static dadosTelaInicio + #1323, #73
    static dadosTelaInicio + #1324, #1145
    static dadosTelaInicio + #1325, #67
    static dadosTelaInicio + #1326, #1146
    static dadosTelaInicio + #1327, #73
    static dadosTelaInicio + #1328, #1147
    static dadosTelaInicio + #1329, #65
    static dadosTelaInicio + #1330, #1148
    static dadosTelaInicio + #1331, #82
    static dadosTelaInicio + #1332, #1149
    static dadosTelaInicio + #1333, #2817
    static dadosTelaInicio + #1334, #65534

; ----------------------------------------------------------------
; ROTULO: imprimeTelaInicioPersonalizada
; FINALIDADE: Passa o endereco da tela inicial compactada para desenhaTelaCompacta.
; ----------------------------------------------------------------
imprimeTelaInicioPersonalizada:
    ; Empilha R0 para preservar seu valor durante esta rotina.
    PUSH R0
    ; Carrega em R0 endereco de memoria do simbolo dadosTelaInicio; LOADN nao consulta a memoria nesse instante.
    LOADN R0, #dadosTelaInicio
    ; Chama a sub-rotina desenhaTelaCompacta; endereco de retorno vai para a pilha.
    CALL desenhaTelaCompacta
    ; Recupera R0 da pilha, na ordem inversa dos PUSH.
    POP R0
    ; Retorna a sub-rotina chamadora usando o endereco salvo na pilha.
    RTS

; TELA GameOver - somente 367 celulas visiveis
; ===== BLOCO GRAFICO: dadosTelaGameOver =====
; Vetor compactado de pares (posicao, caractere+cor) para a tela de derrota/Game Over.
; Cada par ocupa duas palavras consecutivas. Somente celulas visiveis sao armazenadas.
; O valor 65534 e o marcador de fim da lista de pares.
; Exemplo: posicao 163 seguida de 3103 mostra glifo 31 azul na celula 163.
; Nao e codigo executavel: sao dados gerados da arte original.
dadosTelaGameOver: var #735
    static dadosTelaGameOver + #0, #224
    static dadosTelaGameOver + #1, #3072
    static dadosTelaGameOver + #2, #225
    static dadosTelaGameOver + #3, #3072
    static dadosTelaGameOver + #4, #226
    static dadosTelaGameOver + #5, #3072
    static dadosTelaGameOver + #6, #227
    static dadosTelaGameOver + #7, #3072
    static dadosTelaGameOver + #8, #228
    static dadosTelaGameOver + #9, #3072
    static dadosTelaGameOver + #10, #241
    static dadosTelaGameOver + #11, #3102
    static dadosTelaGameOver + #12, #242
    static dadosTelaGameOver + #13, #3103
    static dadosTelaGameOver + #14, #243
    static dadosTelaGameOver + #15, #3103
    static dadosTelaGameOver + #16, #244
    static dadosTelaGameOver + #17, #3103
    static dadosTelaGameOver + #18, #245
    static dadosTelaGameOver + #19, #3103
    static dadosTelaGameOver + #20, #246
    static dadosTelaGameOver + #21, #3103
    static dadosTelaGameOver + #22, #247
    static dadosTelaGameOver + #23, #3103
    static dadosTelaGameOver + #24, #248
    static dadosTelaGameOver + #25, #3103
    static dadosTelaGameOver + #26, #249
    static dadosTelaGameOver + #27, #3103
    static dadosTelaGameOver + #28, #250
    static dadosTelaGameOver + #29, #3103
    static dadosTelaGameOver + #30, #251
    static dadosTelaGameOver + #31, #3103
    static dadosTelaGameOver + #32, #252
    static dadosTelaGameOver + #33, #3103
    static dadosTelaGameOver + #34, #253
    static dadosTelaGameOver + #35, #3103
    static dadosTelaGameOver + #36, #254
    static dadosTelaGameOver + #37, #3103
    static dadosTelaGameOver + #38, #255
    static dadosTelaGameOver + #39, #3103
    static dadosTelaGameOver + #40, #256
    static dadosTelaGameOver + #41, #3103
    static dadosTelaGameOver + #42, #257
    static dadosTelaGameOver + #43, #3103
    static dadosTelaGameOver + #44, #258
    static dadosTelaGameOver + #45, #3103
    static dadosTelaGameOver + #46, #259
    static dadosTelaGameOver + #47, #3103
    static dadosTelaGameOver + #48, #260
    static dadosTelaGameOver + #49, #3103
    static dadosTelaGameOver + #50, #261
    static dadosTelaGameOver + #51, #3103
    static dadosTelaGameOver + #52, #262
    static dadosTelaGameOver + #53, #3103
    static dadosTelaGameOver + #54, #263
    static dadosTelaGameOver + #55, #3103
    static dadosTelaGameOver + #56, #264
    static dadosTelaGameOver + #57, #3103
    static dadosTelaGameOver + #58, #265
    static dadosTelaGameOver + #59, #3103
    static dadosTelaGameOver + #60, #266
    static dadosTelaGameOver + #61, #3103
    static dadosTelaGameOver + #62, #267
    static dadosTelaGameOver + #63, #3103
    static dadosTelaGameOver + #64, #268
    static dadosTelaGameOver + #65, #3103
    static dadosTelaGameOver + #66, #269
    static dadosTelaGameOver + #67, #3103
    static dadosTelaGameOver + #68, #270
    static dadosTelaGameOver + #69, #3103
    static dadosTelaGameOver + #70, #271
    static dadosTelaGameOver + #71, #3103
    static dadosTelaGameOver + #72, #272
    static dadosTelaGameOver + #73, #3103
    static dadosTelaGameOver + #74, #273
    static dadosTelaGameOver + #75, #3103
    static dadosTelaGameOver + #76, #274
    static dadosTelaGameOver + #77, #3103
    static dadosTelaGameOver + #78, #275
    static dadosTelaGameOver + #79, #3103
    static dadosTelaGameOver + #80, #276
    static dadosTelaGameOver + #81, #3103
    static dadosTelaGameOver + #82, #277
    static dadosTelaGameOver + #83, #3103
    static dadosTelaGameOver + #84, #278
    static dadosTelaGameOver + #85, #3100
    static dadosTelaGameOver + #86, #280
    static dadosTelaGameOver + #87, #3072
    static dadosTelaGameOver + #88, #281
    static dadosTelaGameOver + #89, #3103
    static dadosTelaGameOver + #90, #282
    static dadosTelaGameOver + #91, #3072
    static dadosTelaGameOver + #92, #283
    static dadosTelaGameOver + #93, #3072
    static dadosTelaGameOver + #94, #284
    static dadosTelaGameOver + #95, #3072
    static dadosTelaGameOver + #96, #285
    static dadosTelaGameOver + #97, #3072
    static dadosTelaGameOver + #98, #286
    static dadosTelaGameOver + #99, #3072
    static dadosTelaGameOver + #100, #287
    static dadosTelaGameOver + #101, #3072
    static dadosTelaGameOver + #102, #288
    static dadosTelaGameOver + #103, #3072
    static dadosTelaGameOver + #104, #289
    static dadosTelaGameOver + #105, #3072
    static dadosTelaGameOver + #106, #290
    static dadosTelaGameOver + #107, #3072
    static dadosTelaGameOver + #108, #291
    static dadosTelaGameOver + #109, #3072
    static dadosTelaGameOver + #110, #292
    static dadosTelaGameOver + #111, #3072
    static dadosTelaGameOver + #112, #293
    static dadosTelaGameOver + #113, #3072
    static dadosTelaGameOver + #114, #294
    static dadosTelaGameOver + #115, #3072
    static dadosTelaGameOver + #116, #295
    static dadosTelaGameOver + #117, #3072
    static dadosTelaGameOver + #118, #296
    static dadosTelaGameOver + #119, #3072
    static dadosTelaGameOver + #120, #297
    static dadosTelaGameOver + #121, #3072
    static dadosTelaGameOver + #122, #298
    static dadosTelaGameOver + #123, #3072
    static dadosTelaGameOver + #124, #299
    static dadosTelaGameOver + #125, #3072
    static dadosTelaGameOver + #126, #300
    static dadosTelaGameOver + #127, #3072
    static dadosTelaGameOver + #128, #301
    static dadosTelaGameOver + #129, #3072
    static dadosTelaGameOver + #130, #302
    static dadosTelaGameOver + #131, #3072
    static dadosTelaGameOver + #132, #303
    static dadosTelaGameOver + #133, #3072
    static dadosTelaGameOver + #134, #304
    static dadosTelaGameOver + #135, #3072
    static dadosTelaGameOver + #136, #305
    static dadosTelaGameOver + #137, #3072
    static dadosTelaGameOver + #138, #306
    static dadosTelaGameOver + #139, #3072
    static dadosTelaGameOver + #140, #307
    static dadosTelaGameOver + #141, #3072
    static dadosTelaGameOver + #142, #308
    static dadosTelaGameOver + #143, #3072
    static dadosTelaGameOver + #144, #309
    static dadosTelaGameOver + #145, #3072
    static dadosTelaGameOver + #146, #310
    static dadosTelaGameOver + #147, #3072
    static dadosTelaGameOver + #148, #311
    static dadosTelaGameOver + #149, #3072
    static dadosTelaGameOver + #150, #312
    static dadosTelaGameOver + #151, #3072
    static dadosTelaGameOver + #152, #313
    static dadosTelaGameOver + #153, #3072
    static dadosTelaGameOver + #154, #314
    static dadosTelaGameOver + #155, #3072
    static dadosTelaGameOver + #156, #315
    static dadosTelaGameOver + #157, #3072
    static dadosTelaGameOver + #158, #316
    static dadosTelaGameOver + #159, #3072
    static dadosTelaGameOver + #160, #317
    static dadosTelaGameOver + #161, #3072
    static dadosTelaGameOver + #162, #318
    static dadosTelaGameOver + #163, #3103
    static dadosTelaGameOver + #164, #321
    static dadosTelaGameOver + #165, #3103
    static dadosTelaGameOver + #166, #323
    static dadosTelaGameOver + #167, #2847
    static dadosTelaGameOver + #168, #356
    static dadosTelaGameOver + #169, #2847
    static dadosTelaGameOver + #170, #357
    static dadosTelaGameOver + #171, #3072
    static dadosTelaGameOver + #172, #358
    static dadosTelaGameOver + #173, #3103
    static dadosTelaGameOver + #174, #361
    static dadosTelaGameOver + #175, #3103
    static dadosTelaGameOver + #176, #363
    static dadosTelaGameOver + #177, #2304
    static dadosTelaGameOver + #178, #364
    static dadosTelaGameOver + #179, #3072
    static dadosTelaGameOver + #180, #365
    static dadosTelaGameOver + #181, #2335
    static dadosTelaGameOver + #182, #366
    static dadosTelaGameOver + #183, #2335
    static dadosTelaGameOver + #184, #367
    static dadosTelaGameOver + #185, #3072
    static dadosTelaGameOver + #186, #368
    static dadosTelaGameOver + #187, #2304
    static dadosTelaGameOver + #188, #369
    static dadosTelaGameOver + #189, #2304
    static dadosTelaGameOver + #190, #370
    static dadosTelaGameOver + #191, #2335
    static dadosTelaGameOver + #192, #371
    static dadosTelaGameOver + #193, #2304
    static dadosTelaGameOver + #194, #373
    static dadosTelaGameOver + #195, #2335
    static dadosTelaGameOver + #196, #377
    static dadosTelaGameOver + #197, #2335
    static dadosTelaGameOver + #198, #379
    static dadosTelaGameOver + #199, #2335
    static dadosTelaGameOver + #200, #380
    static dadosTelaGameOver + #201, #2335
    static dadosTelaGameOver + #202, #382
    static dadosTelaGameOver + #203, #2304
    static dadosTelaGameOver + #204, #383
    static dadosTelaGameOver + #205, #2335
    static dadosTelaGameOver + #206, #384
    static dadosTelaGameOver + #207, #2304
    static dadosTelaGameOver + #208, #386
    static dadosTelaGameOver + #209, #2335
    static dadosTelaGameOver + #210, #388
    static dadosTelaGameOver + #211, #2335
    static dadosTelaGameOver + #212, #390
    static dadosTelaGameOver + #213, #2335
    static dadosTelaGameOver + #214, #391
    static dadosTelaGameOver + #215, #2335
    static dadosTelaGameOver + #216, #393
    static dadosTelaGameOver + #217, #2335
    static dadosTelaGameOver + #218, #394
    static dadosTelaGameOver + #219, #2335
    static dadosTelaGameOver + #220, #395
    static dadosTelaGameOver + #221, #2304
    static dadosTelaGameOver + #222, #397
    static dadosTelaGameOver + #223, #3072
    static dadosTelaGameOver + #224, #398
    static dadosTelaGameOver + #225, #3103
    static dadosTelaGameOver + #226, #401
    static dadosTelaGameOver + #227, #3103
    static dadosTelaGameOver + #228, #403
    static dadosTelaGameOver + #229, #2304
    static dadosTelaGameOver + #230, #404
    static dadosTelaGameOver + #231, #2335
    static dadosTelaGameOver + #232, #405
    static dadosTelaGameOver + #233, #2304
    static dadosTelaGameOver + #234, #406
    static dadosTelaGameOver + #235, #2304
    static dadosTelaGameOver + #236, #407
    static dadosTelaGameOver + #237, #2335
    static dadosTelaGameOver + #238, #408
    static dadosTelaGameOver + #239, #2304
    static dadosTelaGameOver + #240, #409
    static dadosTelaGameOver + #241, #2335
    static dadosTelaGameOver + #242, #411
    static dadosTelaGameOver + #243, #2335
    static dadosTelaGameOver + #244, #413
    static dadosTelaGameOver + #245, #2335
    static dadosTelaGameOver + #246, #414
    static dadosTelaGameOver + #247, #2335
    static dadosTelaGameOver + #248, #416
    static dadosTelaGameOver + #249, #2335
    static dadosTelaGameOver + #250, #417
    static dadosTelaGameOver + #251, #2335
    static dadosTelaGameOver + #252, #419
    static dadosTelaGameOver + #253, #2335
    static dadosTelaGameOver + #254, #422
    static dadosTelaGameOver + #255, #2335
    static dadosTelaGameOver + #256, #423
    static dadosTelaGameOver + #257, #2304
    static dadosTelaGameOver + #258, #424
    static dadosTelaGameOver + #259, #2335
    static dadosTelaGameOver + #260, #426
    static dadosTelaGameOver + #261, #2335
    static dadosTelaGameOver + #262, #427
    static dadosTelaGameOver + #263, #2304
    static dadosTelaGameOver + #264, #428
    static dadosTelaGameOver + #265, #2335
    static dadosTelaGameOver + #266, #430
    static dadosTelaGameOver + #267, #2335
    static dadosTelaGameOver + #268, #433
    static dadosTelaGameOver + #269, #2335
    static dadosTelaGameOver + #270, #435
    static dadosTelaGameOver + #271, #2335
    static dadosTelaGameOver + #272, #437
    static dadosTelaGameOver + #273, #3072
    static dadosTelaGameOver + #274, #438
    static dadosTelaGameOver + #275, #3103
    static dadosTelaGameOver + #276, #441
    static dadosTelaGameOver + #277, #3103
    static dadosTelaGameOver + #278, #443
    static dadosTelaGameOver + #279, #2304
    static dadosTelaGameOver + #280, #444
    static dadosTelaGameOver + #281, #2335
    static dadosTelaGameOver + #282, #447
    static dadosTelaGameOver + #283, #2335
    static dadosTelaGameOver + #284, #448
    static dadosTelaGameOver + #285, #2304
    static dadosTelaGameOver + #286, #449
    static dadosTelaGameOver + #287, #2335
    static dadosTelaGameOver + #288, #451
    static dadosTelaGameOver + #289, #2335
    static dadosTelaGameOver + #290, #453
    static dadosTelaGameOver + #291, #2335
    static dadosTelaGameOver + #292, #455
    static dadosTelaGameOver + #293, #2335
    static dadosTelaGameOver + #294, #457
    static dadosTelaGameOver + #295, #2335
    static dadosTelaGameOver + #296, #459
    static dadosTelaGameOver + #297, #2335
    static dadosTelaGameOver + #298, #462
    static dadosTelaGameOver + #299, #2335
    static dadosTelaGameOver + #300, #463
    static dadosTelaGameOver + #301, #2304
    static dadosTelaGameOver + #302, #464
    static dadosTelaGameOver + #303, #2335
    static dadosTelaGameOver + #304, #466
    static dadosTelaGameOver + #305, #2335
    static dadosTelaGameOver + #306, #467
    static dadosTelaGameOver + #307, #2304
    static dadosTelaGameOver + #308, #468
    static dadosTelaGameOver + #309, #2335
    static dadosTelaGameOver + #310, #470
    static dadosTelaGameOver + #311, #2335
    static dadosTelaGameOver + #312, #473
    static dadosTelaGameOver + #313, #2335
    static dadosTelaGameOver + #314, #475
    static dadosTelaGameOver + #315, #2335
    static dadosTelaGameOver + #316, #477
    static dadosTelaGameOver + #317, #3072
    static dadosTelaGameOver + #318, #478
    static dadosTelaGameOver + #319, #3103
    static dadosTelaGameOver + #320, #481
    static dadosTelaGameOver + #321, #3103
    static dadosTelaGameOver + #322, #483
    static dadosTelaGameOver + #323, #2304
    static dadosTelaGameOver + #324, #484
    static dadosTelaGameOver + #325, #2335
    static dadosTelaGameOver + #326, #488
    static dadosTelaGameOver + #327, #2304
    static dadosTelaGameOver + #328, #489
    static dadosTelaGameOver + #329, #2335
    static dadosTelaGameOver + #330, #490
    static dadosTelaGameOver + #331, #2335
    static dadosTelaGameOver + #332, #491
    static dadosTelaGameOver + #333, #2335
    static dadosTelaGameOver + #334, #493
    static dadosTelaGameOver + #335, #2335
    static dadosTelaGameOver + #336, #495
    static dadosTelaGameOver + #337, #2335
    static dadosTelaGameOver + #338, #497
    static dadosTelaGameOver + #339, #2335
    static dadosTelaGameOver + #340, #499
    static dadosTelaGameOver + #341, #2335
    static dadosTelaGameOver + #342, #500
    static dadosTelaGameOver + #343, #2335
    static dadosTelaGameOver + #344, #502
    static dadosTelaGameOver + #345, #2335
    static dadosTelaGameOver + #346, #503
    static dadosTelaGameOver + #347, #2304
    static dadosTelaGameOver + #348, #504
    static dadosTelaGameOver + #349, #2335
    static dadosTelaGameOver + #350, #506
    static dadosTelaGameOver + #351, #2335
    static dadosTelaGameOver + #352, #507
    static dadosTelaGameOver + #353, #2304
    static dadosTelaGameOver + #354, #508
    static dadosTelaGameOver + #355, #2335
    static dadosTelaGameOver + #356, #510
    static dadosTelaGameOver + #357, #2335
    static dadosTelaGameOver + #358, #511
    static dadosTelaGameOver + #359, #2335
    static dadosTelaGameOver + #360, #513
    static dadosTelaGameOver + #361, #2335
    static dadosTelaGameOver + #362, #515
    static dadosTelaGameOver + #363, #2335
    static dadosTelaGameOver + #364, #516
    static dadosTelaGameOver + #365, #3072
    static dadosTelaGameOver + #366, #517
    static dadosTelaGameOver + #367, #3072
    static dadosTelaGameOver + #368, #518
    static dadosTelaGameOver + #369, #3103
    static dadosTelaGameOver + #370, #521
    static dadosTelaGameOver + #371, #3103
    static dadosTelaGameOver + #372, #523
    static dadosTelaGameOver + #373, #2304
    static dadosTelaGameOver + #374, #524
    static dadosTelaGameOver + #375, #2335
    static dadosTelaGameOver + #376, #526
    static dadosTelaGameOver + #377, #2335
    static dadosTelaGameOver + #378, #527
    static dadosTelaGameOver + #379, #2335
    static dadosTelaGameOver + #380, #528
    static dadosTelaGameOver + #381, #2304
    static dadosTelaGameOver + #382, #529
    static dadosTelaGameOver + #383, #2335
    static dadosTelaGameOver + #384, #531
    static dadosTelaGameOver + #385, #2335
    static dadosTelaGameOver + #386, #533
    static dadosTelaGameOver + #387, #2335
    static dadosTelaGameOver + #388, #535
    static dadosTelaGameOver + #389, #2335
    static dadosTelaGameOver + #390, #536
    static dadosTelaGameOver + #391, #2304
    static dadosTelaGameOver + #392, #537
    static dadosTelaGameOver + #393, #2335
    static dadosTelaGameOver + #394, #539
    static dadosTelaGameOver + #395, #2335
    static dadosTelaGameOver + #396, #542
    static dadosTelaGameOver + #397, #2335
    static dadosTelaGameOver + #398, #543
    static dadosTelaGameOver + #399, #2304
    static dadosTelaGameOver + #400, #544
    static dadosTelaGameOver + #401, #2335
    static dadosTelaGameOver + #402, #546
    static dadosTelaGameOver + #403, #2335
    static dadosTelaGameOver + #404, #547
    static dadosTelaGameOver + #405, #2304
    static dadosTelaGameOver + #406, #548
    static dadosTelaGameOver + #407, #2335
    static dadosTelaGameOver + #408, #550
    static dadosTelaGameOver + #409, #2335
    static dadosTelaGameOver + #410, #551
    static dadosTelaGameOver + #411, #2304
    static dadosTelaGameOver + #412, #553
    static dadosTelaGameOver + #413, #2335
    static dadosTelaGameOver + #414, #554
    static dadosTelaGameOver + #415, #2335
    static dadosTelaGameOver + #416, #555
    static dadosTelaGameOver + #417, #2304
    static dadosTelaGameOver + #418, #556
    static dadosTelaGameOver + #419, #3072
    static dadosTelaGameOver + #420, #558
    static dadosTelaGameOver + #421, #3103
    static dadosTelaGameOver + #422, #561
    static dadosTelaGameOver + #423, #3103
    static dadosTelaGameOver + #424, #563
    static dadosTelaGameOver + #425, #2304
    static dadosTelaGameOver + #426, #564
    static dadosTelaGameOver + #427, #2335
    static dadosTelaGameOver + #428, #567
    static dadosTelaGameOver + #429, #2335
    static dadosTelaGameOver + #430, #568
    static dadosTelaGameOver + #431, #2304
    static dadosTelaGameOver + #432, #569
    static dadosTelaGameOver + #433, #2335
    static dadosTelaGameOver + #434, #571
    static dadosTelaGameOver + #435, #2335
    static dadosTelaGameOver + #436, #573
    static dadosTelaGameOver + #437, #2335
    static dadosTelaGameOver + #438, #575
    static dadosTelaGameOver + #439, #2335
    static dadosTelaGameOver + #440, #576
    static dadosTelaGameOver + #441, #2304
    static dadosTelaGameOver + #442, #577
    static dadosTelaGameOver + #443, #2335
    static dadosTelaGameOver + #444, #579
    static dadosTelaGameOver + #445, #2335
    static dadosTelaGameOver + #446, #582
    static dadosTelaGameOver + #447, #2335
    static dadosTelaGameOver + #448, #583
    static dadosTelaGameOver + #449, #2304
    static dadosTelaGameOver + #450, #584
    static dadosTelaGameOver + #451, #2335
    static dadosTelaGameOver + #452, #586
    static dadosTelaGameOver + #453, #2335
    static dadosTelaGameOver + #454, #587
    static dadosTelaGameOver + #455, #2304
    static dadosTelaGameOver + #456, #588
    static dadosTelaGameOver + #457, #2335
    static dadosTelaGameOver + #458, #590
    static dadosTelaGameOver + #459, #2335
    static dadosTelaGameOver + #460, #593
    static dadosTelaGameOver + #461, #2335
    static dadosTelaGameOver + #462, #595
    static dadosTelaGameOver + #463, #2335
    static dadosTelaGameOver + #464, #598
    static dadosTelaGameOver + #465, #3103
    static dadosTelaGameOver + #466, #601
    static dadosTelaGameOver + #467, #3103
    static dadosTelaGameOver + #468, #603
    static dadosTelaGameOver + #469, #2304
    static dadosTelaGameOver + #470, #604
    static dadosTelaGameOver + #471, #2335
    static dadosTelaGameOver + #472, #607
    static dadosTelaGameOver + #473, #2335
    static dadosTelaGameOver + #474, #608
    static dadosTelaGameOver + #475, #2304
    static dadosTelaGameOver + #476, #609
    static dadosTelaGameOver + #477, #2335
    static dadosTelaGameOver + #478, #611
    static dadosTelaGameOver + #479, #2335
    static dadosTelaGameOver + #480, #613
    static dadosTelaGameOver + #481, #2335
    static dadosTelaGameOver + #482, #615
    static dadosTelaGameOver + #483, #2335
    static dadosTelaGameOver + #484, #617
    static dadosTelaGameOver + #485, #2335
    static dadosTelaGameOver + #486, #619
    static dadosTelaGameOver + #487, #2335
    static dadosTelaGameOver + #488, #622
    static dadosTelaGameOver + #489, #2335
    static dadosTelaGameOver + #490, #623
    static dadosTelaGameOver + #491, #2304
    static dadosTelaGameOver + #492, #624
    static dadosTelaGameOver + #493, #2335
    static dadosTelaGameOver + #494, #626
    static dadosTelaGameOver + #495, #2335
    static dadosTelaGameOver + #496, #627
    static dadosTelaGameOver + #497, #2335
    static dadosTelaGameOver + #498, #628
    static dadosTelaGameOver + #499, #2335
    static dadosTelaGameOver + #500, #630
    static dadosTelaGameOver + #501, #2335
    static dadosTelaGameOver + #502, #633
    static dadosTelaGameOver + #503, #2335
    static dadosTelaGameOver + #504, #634
    static dadosTelaGameOver + #505, #3072
    static dadosTelaGameOver + #506, #635
    static dadosTelaGameOver + #507, #2335
    static dadosTelaGameOver + #508, #638
    static dadosTelaGameOver + #509, #3103
    static dadosTelaGameOver + #510, #641
    static dadosTelaGameOver + #511, #3103
    static dadosTelaGameOver + #512, #643
    static dadosTelaGameOver + #513, #2304
    static dadosTelaGameOver + #514, #644
    static dadosTelaGameOver + #515, #3072
    static dadosTelaGameOver + #516, #645
    static dadosTelaGameOver + #517, #2335
    static dadosTelaGameOver + #518, #646
    static dadosTelaGameOver + #519, #2335
    static dadosTelaGameOver + #520, #647
    static dadosTelaGameOver + #521, #3072
    static dadosTelaGameOver + #522, #648
    static dadosTelaGameOver + #523, #2304
    static dadosTelaGameOver + #524, #649
    static dadosTelaGameOver + #525, #2335
    static dadosTelaGameOver + #526, #651
    static dadosTelaGameOver + #527, #2335
    static dadosTelaGameOver + #528, #653
    static dadosTelaGameOver + #529, #2335
    static dadosTelaGameOver + #530, #655
    static dadosTelaGameOver + #531, #2335
    static dadosTelaGameOver + #532, #657
    static dadosTelaGameOver + #533, #2335
    static dadosTelaGameOver + #534, #659
    static dadosTelaGameOver + #535, #2335
    static dadosTelaGameOver + #536, #660
    static dadosTelaGameOver + #537, #2335
    static dadosTelaGameOver + #538, #662
    static dadosTelaGameOver + #539, #2304
    static dadosTelaGameOver + #540, #663
    static dadosTelaGameOver + #541, #2335
    static dadosTelaGameOver + #542, #664
    static dadosTelaGameOver + #543, #2304
    static dadosTelaGameOver + #544, #666
    static dadosTelaGameOver + #545, #2304
    static dadosTelaGameOver + #546, #667
    static dadosTelaGameOver + #547, #2335
    static dadosTelaGameOver + #548, #668
    static dadosTelaGameOver + #549, #2304
    static dadosTelaGameOver + #550, #670
    static dadosTelaGameOver + #551, #2335
    static dadosTelaGameOver + #552, #671
    static dadosTelaGameOver + #553, #2335
    static dadosTelaGameOver + #554, #673
    static dadosTelaGameOver + #555, #2335
    static dadosTelaGameOver + #556, #674
    static dadosTelaGameOver + #557, #3072
    static dadosTelaGameOver + #558, #675
    static dadosTelaGameOver + #559, #2335
    static dadosTelaGameOver + #560, #678
    static dadosTelaGameOver + #561, #3103
    static dadosTelaGameOver + #562, #681
    static dadosTelaGameOver + #563, #3103
    static dadosTelaGameOver + #564, #683
    static dadosTelaGameOver + #565, #2847
    static dadosTelaGameOver + #566, #688
    static dadosTelaGameOver + #567, #2304
    static dadosTelaGameOver + #568, #712
    static dadosTelaGameOver + #569, #3072
    static dadosTelaGameOver + #570, #713
    static dadosTelaGameOver + #571, #3072
    static dadosTelaGameOver + #572, #716
    static dadosTelaGameOver + #573, #2847
    static dadosTelaGameOver + #574, #718
    static dadosTelaGameOver + #575, #3103
    static dadosTelaGameOver + #576, #721
    static dadosTelaGameOver + #577, #3103
    static dadosTelaGameOver + #578, #724
    static dadosTelaGameOver + #579, #3072
    static dadosTelaGameOver + #580, #725
    static dadosTelaGameOver + #581, #3072
    static dadosTelaGameOver + #582, #726
    static dadosTelaGameOver + #583, #3072
    static dadosTelaGameOver + #584, #727
    static dadosTelaGameOver + #585, #3072
    static dadosTelaGameOver + #586, #751
    static dadosTelaGameOver + #587, #3072
    static dadosTelaGameOver + #588, #752
    static dadosTelaGameOver + #589, #3072
    static dadosTelaGameOver + #590, #753
    static dadosTelaGameOver + #591, #3072
    static dadosTelaGameOver + #592, #754
    static dadosTelaGameOver + #593, #3072
    static dadosTelaGameOver + #594, #755
    static dadosTelaGameOver + #595, #3072
    static dadosTelaGameOver + #596, #758
    static dadosTelaGameOver + #597, #3103
    static dadosTelaGameOver + #598, #761
    static dadosTelaGameOver + #599, #3099
    static dadosTelaGameOver + #600, #762
    static dadosTelaGameOver + #601, #3103
    static dadosTelaGameOver + #602, #763
    static dadosTelaGameOver + #603, #3103
    static dadosTelaGameOver + #604, #764
    static dadosTelaGameOver + #605, #3103
    static dadosTelaGameOver + #606, #765
    static dadosTelaGameOver + #607, #3103
    static dadosTelaGameOver + #608, #766
    static dadosTelaGameOver + #609, #3103
    static dadosTelaGameOver + #610, #767
    static dadosTelaGameOver + #611, #3103
    static dadosTelaGameOver + #612, #768
    static dadosTelaGameOver + #613, #3103
    static dadosTelaGameOver + #614, #769
    static dadosTelaGameOver + #615, #3103
    static dadosTelaGameOver + #616, #770
    static dadosTelaGameOver + #617, #3103
    static dadosTelaGameOver + #618, #771
    static dadosTelaGameOver + #619, #3103
    static dadosTelaGameOver + #620, #772
    static dadosTelaGameOver + #621, #3103
    static dadosTelaGameOver + #622, #773
    static dadosTelaGameOver + #623, #3103
    static dadosTelaGameOver + #624, #774
    static dadosTelaGameOver + #625, #3103
    static dadosTelaGameOver + #626, #775
    static dadosTelaGameOver + #627, #3103
    static dadosTelaGameOver + #628, #776
    static dadosTelaGameOver + #629, #3103
    static dadosTelaGameOver + #630, #777
    static dadosTelaGameOver + #631, #3103
    static dadosTelaGameOver + #632, #778
    static dadosTelaGameOver + #633, #3103
    static dadosTelaGameOver + #634, #779
    static dadosTelaGameOver + #635, #3103
    static dadosTelaGameOver + #636, #780
    static dadosTelaGameOver + #637, #3103
    static dadosTelaGameOver + #638, #781
    static dadosTelaGameOver + #639, #3103
    static dadosTelaGameOver + #640, #782
    static dadosTelaGameOver + #641, #3103
    static dadosTelaGameOver + #642, #783
    static dadosTelaGameOver + #643, #3103
    static dadosTelaGameOver + #644, #784
    static dadosTelaGameOver + #645, #3103
    static dadosTelaGameOver + #646, #785
    static dadosTelaGameOver + #647, #3103
    static dadosTelaGameOver + #648, #786
    static dadosTelaGameOver + #649, #3103
    static dadosTelaGameOver + #650, #787
    static dadosTelaGameOver + #651, #3103
    static dadosTelaGameOver + #652, #788
    static dadosTelaGameOver + #653, #3103
    static dadosTelaGameOver + #654, #789
    static dadosTelaGameOver + #655, #3103
    static dadosTelaGameOver + #656, #790
    static dadosTelaGameOver + #657, #3103
    static dadosTelaGameOver + #658, #791
    static dadosTelaGameOver + #659, #3103
    static dadosTelaGameOver + #660, #792
    static dadosTelaGameOver + #661, #3103
    static dadosTelaGameOver + #662, #793
    static dadosTelaGameOver + #663, #3103
    static dadosTelaGameOver + #664, #794
    static dadosTelaGameOver + #665, #3103
    static dadosTelaGameOver + #666, #795
    static dadosTelaGameOver + #667, #3103
    static dadosTelaGameOver + #668, #796
    static dadosTelaGameOver + #669, #3103
    static dadosTelaGameOver + #670, #797
    static dadosTelaGameOver + #671, #3103
    static dadosTelaGameOver + #672, #798
    static dadosTelaGameOver + #673, #3101
    static dadosTelaGameOver + #674, #799
    static dadosTelaGameOver + #675, #3072
    static dadosTelaGameOver + #676, #830
    static dadosTelaGameOver + #677, #3072
    static dadosTelaGameOver + #678, #831
    static dadosTelaGameOver + #679, #3072
    static dadosTelaGameOver + #680, #832
    static dadosTelaGameOver + #681, #3072
    static dadosTelaGameOver + #682, #833
    static dadosTelaGameOver + #683, #3072
    static dadosTelaGameOver + #684, #834
    static dadosTelaGameOver + #685, #3072
    static dadosTelaGameOver + #686, #835
    static dadosTelaGameOver + #687, #3072
    static dadosTelaGameOver + #688, #836
    static dadosTelaGameOver + #689, #3072
    static dadosTelaGameOver + #690, #837
    static dadosTelaGameOver + #691, #3072
    static dadosTelaGameOver + #692, #838
    static dadosTelaGameOver + #693, #3072
    static dadosTelaGameOver + #694, #839
    static dadosTelaGameOver + #695, #3072
    static dadosTelaGameOver + #696, #873
    static dadosTelaGameOver + #697, #3072
    static dadosTelaGameOver + #698, #874
    static dadosTelaGameOver + #699, #3072
    static dadosTelaGameOver + #700, #892
    static dadosTelaGameOver + #701, #82
    static dadosTelaGameOver + #702, #893
    static dadosTelaGameOver + #703, #2560
    static dadosTelaGameOver + #704, #894
    static dadosTelaGameOver + #705, #80
    static dadosTelaGameOver + #706, #895
    static dadosTelaGameOver + #707, #65
    static dadosTelaGameOver + #708, #896
    static dadosTelaGameOver + #709, #82
    static dadosTelaGameOver + #710, #897
    static dadosTelaGameOver + #711, #65
    static dadosTelaGameOver + #712, #898
    static dadosTelaGameOver + #713, #2560
    static dadosTelaGameOver + #714, #899
    static dadosTelaGameOver + #715, #82
    static dadosTelaGameOver + #716, #900
    static dadosTelaGameOver + #717, #69
    static dadosTelaGameOver + #718, #901
    static dadosTelaGameOver + #719, #73
    static dadosTelaGameOver + #720, #902
    static dadosTelaGameOver + #721, #78
    static dadosTelaGameOver + #722, #903
    static dadosTelaGameOver + #723, #73
    static dadosTelaGameOver + #724, #904
    static dadosTelaGameOver + #725, #67
    static dadosTelaGameOver + #726, #905
    static dadosTelaGameOver + #727, #73
    static dadosTelaGameOver + #728, #906
    static dadosTelaGameOver + #729, #65
    static dadosTelaGameOver + #730, #907
    static dadosTelaGameOver + #731, #82
    static dadosTelaGameOver + #732, #908
    static dadosTelaGameOver + #733, #2560
    static dadosTelaGameOver + #734, #65534

; ----------------------------------------------------------------
; ROTULO: imprimeTelaGameOverPersonalizada
; FINALIDADE: Passa o endereco da tela de Game Over compactada para desenhaTelaCompacta.
; ----------------------------------------------------------------
imprimeTelaGameOverPersonalizada:
    ; Empilha R0 para preservar seu valor durante esta rotina.
    PUSH R0
    ; Carrega em R0 endereco de memoria do simbolo dadosTelaGameOver; LOADN nao consulta a memoria nesse instante.
    LOADN R0, #dadosTelaGameOver
    ; Chama a sub-rotina desenhaTelaCompacta; endereco de retorno vai para a pilha.
    CALL desenhaTelaCompacta
    ; Recupera R0 da pilha, na ordem inversa dos PUSH.
    POP R0
    ; Retorna a sub-rotina chamadora usando o endereco salvo na pilha.
    RTS

; TELA Vitoria - somente 380 celulas visiveis
; ===== BLOCO GRAFICO: dadosTelaVitoria =====
; Vetor compactado de pares (posicao, caractere+cor) para a tela de vitoria.
; Cada par ocupa duas palavras consecutivas. Somente celulas visiveis sao armazenadas.
; O valor 65534 e o marcador de fim da lista de pares.
; Exemplo: posicao 163 seguida de 3103 mostra glifo 31 azul na celula 163.
; Nao e codigo executavel: sao dados gerados da arte original.
dadosTelaVitoria: var #761
    static dadosTelaVitoria + #0, #126
    static dadosTelaVitoria + #1, #2816
    static dadosTelaVitoria + #2, #127
    static dadosTelaVitoria + #3, #2816
    static dadosTelaVitoria + #4, #128
    static dadosTelaVitoria + #5, #2816
    static dadosTelaVitoria + #6, #129
    static dadosTelaVitoria + #7, #2816
    static dadosTelaVitoria + #8, #132
    static dadosTelaVitoria + #9, #2847
    static dadosTelaVitoria + #10, #133
    static dadosTelaVitoria + #11, #2847
    static dadosTelaVitoria + #12, #134
    static dadosTelaVitoria + #13, #2847
    static dadosTelaVitoria + #14, #143
    static dadosTelaVitoria + #15, #2847
    static dadosTelaVitoria + #16, #144
    static dadosTelaVitoria + #17, #2847
    static dadosTelaVitoria + #18, #145
    static dadosTelaVitoria + #19, #2847
    static dadosTelaVitoria + #20, #148
    static dadosTelaVitoria + #21, #2816
    static dadosTelaVitoria + #22, #149
    static dadosTelaVitoria + #23, #2816
    static dadosTelaVitoria + #24, #150
    static dadosTelaVitoria + #25, #2816
    static dadosTelaVitoria + #26, #166
    static dadosTelaVitoria + #27, #2816
    static dadosTelaVitoria + #28, #167
    static dadosTelaVitoria + #29, #2816
    static dadosTelaVitoria + #30, #168
    static dadosTelaVitoria + #31, #2847
    static dadosTelaVitoria + #32, #169
    static dadosTelaVitoria + #33, #2847
    static dadosTelaVitoria + #34, #170
    static dadosTelaVitoria + #35, #2847
    static dadosTelaVitoria + #36, #172
    static dadosTelaVitoria + #37, #2847
    static dadosTelaVitoria + #38, #173
    static dadosTelaVitoria + #39, #2847
    static dadosTelaVitoria + #40, #174
    static dadosTelaVitoria + #41, #2847
    static dadosTelaVitoria + #42, #183
    static dadosTelaVitoria + #43, #2847
    static dadosTelaVitoria + #44, #184
    static dadosTelaVitoria + #45, #2847
    static dadosTelaVitoria + #46, #185
    static dadosTelaVitoria + #47, #2847
    static dadosTelaVitoria + #48, #187
    static dadosTelaVitoria + #49, #2847
    static dadosTelaVitoria + #50, #188
    static dadosTelaVitoria + #51, #2847
    static dadosTelaVitoria + #52, #189
    static dadosTelaVitoria + #53, #2847
    static dadosTelaVitoria + #54, #190
    static dadosTelaVitoria + #55, #2816
    static dadosTelaVitoria + #56, #206
    static dadosTelaVitoria + #57, #2816
    static dadosTelaVitoria + #58, #207
    static dadosTelaVitoria + #59, #2847
    static dadosTelaVitoria + #60, #208
    static dadosTelaVitoria + #61, #2847
    static dadosTelaVitoria + #62, #209
    static dadosTelaVitoria + #63, #2847
    static dadosTelaVitoria + #64, #210
    static dadosTelaVitoria + #65, #2847
    static dadosTelaVitoria + #66, #211
    static dadosTelaVitoria + #67, #2847
    static dadosTelaVitoria + #68, #212
    static dadosTelaVitoria + #69, #2847
    static dadosTelaVitoria + #70, #213
    static dadosTelaVitoria + #71, #2847
    static dadosTelaVitoria + #72, #214
    static dadosTelaVitoria + #73, #2847
    static dadosTelaVitoria + #74, #215
    static dadosTelaVitoria + #75, #2847
    static dadosTelaVitoria + #76, #222
    static dadosTelaVitoria + #77, #2847
    static dadosTelaVitoria + #78, #223
    static dadosTelaVitoria + #79, #2847
    static dadosTelaVitoria + #80, #224
    static dadosTelaVitoria + #81, #31
    static dadosTelaVitoria + #82, #225
    static dadosTelaVitoria + #83, #2847
    static dadosTelaVitoria + #84, #226
    static dadosTelaVitoria + #85, #2847
    static dadosTelaVitoria + #86, #227
    static dadosTelaVitoria + #87, #2847
    static dadosTelaVitoria + #88, #228
    static dadosTelaVitoria + #89, #2847
    static dadosTelaVitoria + #90, #229
    static dadosTelaVitoria + #91, #2847
    static dadosTelaVitoria + #92, #230
    static dadosTelaVitoria + #93, #2847
    static dadosTelaVitoria + #94, #231
    static dadosTelaVitoria + #95, #2816
    static dadosTelaVitoria + #96, #246
    static dadosTelaVitoria + #97, #2847
    static dadosTelaVitoria + #98, #247
    static dadosTelaVitoria + #99, #2847
    static dadosTelaVitoria + #100, #251
    static dadosTelaVitoria + #101, #2847
    static dadosTelaVitoria + #102, #252
    static dadosTelaVitoria + #103, #2847
    static dadosTelaVitoria + #104, #253
    static dadosTelaVitoria + #105, #2847
    static dadosTelaVitoria + #106, #254
    static dadosTelaVitoria + #107, #2847
    static dadosTelaVitoria + #108, #255
    static dadosTelaVitoria + #109, #2847
    static dadosTelaVitoria + #110, #256
    static dadosTelaVitoria + #111, #2847
    static dadosTelaVitoria + #112, #261
    static dadosTelaVitoria + #113, #2847
    static dadosTelaVitoria + #114, #262
    static dadosTelaVitoria + #115, #2847
    static dadosTelaVitoria + #116, #263
    static dadosTelaVitoria + #117, #2847
    static dadosTelaVitoria + #118, #264
    static dadosTelaVitoria + #119, #2847
    static dadosTelaVitoria + #120, #265
    static dadosTelaVitoria + #121, #2847
    static dadosTelaVitoria + #122, #266
    static dadosTelaVitoria + #123, #2847
    static dadosTelaVitoria + #124, #267
    static dadosTelaVitoria + #125, #2816
    static dadosTelaVitoria + #126, #268
    static dadosTelaVitoria + #127, #2816
    static dadosTelaVitoria + #128, #269
    static dadosTelaVitoria + #129, #2816
    static dadosTelaVitoria + #130, #270
    static dadosTelaVitoria + #131, #2847
    static dadosTelaVitoria + #132, #271
    static dadosTelaVitoria + #133, #2847
    static dadosTelaVitoria + #134, #286
    static dadosTelaVitoria + #135, #2847
    static dadosTelaVitoria + #136, #287
    static dadosTelaVitoria + #137, #2847
    static dadosTelaVitoria + #138, #292
    static dadosTelaVitoria + #139, #2847
    static dadosTelaVitoria + #140, #293
    static dadosTelaVitoria + #141, #2847
    static dadosTelaVitoria + #142, #294
    static dadosTelaVitoria + #143, #2847
    static dadosTelaVitoria + #144, #295
    static dadosTelaVitoria + #145, #2847
    static dadosTelaVitoria + #146, #296
    static dadosTelaVitoria + #147, #2847
    static dadosTelaVitoria + #148, #301
    static dadosTelaVitoria + #149, #2847
    static dadosTelaVitoria + #150, #302
    static dadosTelaVitoria + #151, #2847
    static dadosTelaVitoria + #152, #303
    static dadosTelaVitoria + #153, #2847
    static dadosTelaVitoria + #154, #304
    static dadosTelaVitoria + #155, #31
    static dadosTelaVitoria + #156, #305
    static dadosTelaVitoria + #157, #2847
    static dadosTelaVitoria + #158, #309
    static dadosTelaVitoria + #159, #2816
    static dadosTelaVitoria + #160, #310
    static dadosTelaVitoria + #161, #2847
    static dadosTelaVitoria + #162, #311
    static dadosTelaVitoria + #163, #2847
    static dadosTelaVitoria + #164, #326
    static dadosTelaVitoria + #165, #2847
    static dadosTelaVitoria + #166, #327
    static dadosTelaVitoria + #167, #2847
    static dadosTelaVitoria + #168, #332
    static dadosTelaVitoria + #169, #2847
    static dadosTelaVitoria + #170, #333
    static dadosTelaVitoria + #171, #2847
    static dadosTelaVitoria + #172, #334
    static dadosTelaVitoria + #173, #2847
    static dadosTelaVitoria + #174, #335
    static dadosTelaVitoria + #175, #2847
    static dadosTelaVitoria + #176, #336
    static dadosTelaVitoria + #177, #2847
    static dadosTelaVitoria + #178, #337
    static dadosTelaVitoria + #179, #2847
    static dadosTelaVitoria + #180, #340
    static dadosTelaVitoria + #181, #2847
    static dadosTelaVitoria + #182, #341
    static dadosTelaVitoria + #183, #2847
    static dadosTelaVitoria + #184, #342
    static dadosTelaVitoria + #185, #2847
    static dadosTelaVitoria + #186, #343
    static dadosTelaVitoria + #187, #2847
    static dadosTelaVitoria + #188, #344
    static dadosTelaVitoria + #189, #31
    static dadosTelaVitoria + #190, #345
    static dadosTelaVitoria + #191, #2847
    static dadosTelaVitoria + #192, #350
    static dadosTelaVitoria + #193, #2847
    static dadosTelaVitoria + #194, #351
    static dadosTelaVitoria + #195, #2847
    static dadosTelaVitoria + #196, #366
    static dadosTelaVitoria + #197, #2847
    static dadosTelaVitoria + #198, #367
    static dadosTelaVitoria + #199, #2847
    static dadosTelaVitoria + #200, #372
    static dadosTelaVitoria + #201, #2847
    static dadosTelaVitoria + #202, #373
    static dadosTelaVitoria + #203, #2847
    static dadosTelaVitoria + #204, #374
    static dadosTelaVitoria + #205, #2847
    static dadosTelaVitoria + #206, #375
    static dadosTelaVitoria + #207, #2847
    static dadosTelaVitoria + #208, #376
    static dadosTelaVitoria + #209, #2847
    static dadosTelaVitoria + #210, #377
    static dadosTelaVitoria + #211, #2847
    static dadosTelaVitoria + #212, #378
    static dadosTelaVitoria + #213, #2847
    static dadosTelaVitoria + #214, #379
    static dadosTelaVitoria + #215, #2847
    static dadosTelaVitoria + #216, #380
    static dadosTelaVitoria + #217, #2847
    static dadosTelaVitoria + #218, #381
    static dadosTelaVitoria + #219, #2847
    static dadosTelaVitoria + #220, #382
    static dadosTelaVitoria + #221, #2847
    static dadosTelaVitoria + #222, #383
    static dadosTelaVitoria + #223, #2847
    static dadosTelaVitoria + #224, #384
    static dadosTelaVitoria + #225, #31
    static dadosTelaVitoria + #226, #385
    static dadosTelaVitoria + #227, #2847
    static dadosTelaVitoria + #228, #390
    static dadosTelaVitoria + #229, #2847
    static dadosTelaVitoria + #230, #391
    static dadosTelaVitoria + #231, #2847
    static dadosTelaVitoria + #232, #406
    static dadosTelaVitoria + #233, #2847
    static dadosTelaVitoria + #234, #407
    static dadosTelaVitoria + #235, #2847
    static dadosTelaVitoria + #236, #412
    static dadosTelaVitoria + #237, #2847
    static dadosTelaVitoria + #238, #413
    static dadosTelaVitoria + #239, #2847
    static dadosTelaVitoria + #240, #414
    static dadosTelaVitoria + #241, #2847
    static dadosTelaVitoria + #242, #415
    static dadosTelaVitoria + #243, #2847
    static dadosTelaVitoria + #244, #416
    static dadosTelaVitoria + #245, #2847
    static dadosTelaVitoria + #246, #417
    static dadosTelaVitoria + #247, #2847
    static dadosTelaVitoria + #248, #418
    static dadosTelaVitoria + #249, #2847
    static dadosTelaVitoria + #250, #419
    static dadosTelaVitoria + #251, #2847
    static dadosTelaVitoria + #252, #420
    static dadosTelaVitoria + #253, #2847
    static dadosTelaVitoria + #254, #421
    static dadosTelaVitoria + #255, #2847
    static dadosTelaVitoria + #256, #422
    static dadosTelaVitoria + #257, #2847
    static dadosTelaVitoria + #258, #423
    static dadosTelaVitoria + #259, #2847
    static dadosTelaVitoria + #260, #424
    static dadosTelaVitoria + #261, #31
    static dadosTelaVitoria + #262, #425
    static dadosTelaVitoria + #263, #2847
    static dadosTelaVitoria + #264, #430
    static dadosTelaVitoria + #265, #2847
    static dadosTelaVitoria + #266, #431
    static dadosTelaVitoria + #267, #2847
    static dadosTelaVitoria + #268, #446
    static dadosTelaVitoria + #269, #2847
    static dadosTelaVitoria + #270, #447
    static dadosTelaVitoria + #271, #2847
    static dadosTelaVitoria + #272, #451
    static dadosTelaVitoria + #273, #2847
    static dadosTelaVitoria + #274, #452
    static dadosTelaVitoria + #275, #2847
    static dadosTelaVitoria + #276, #453
    static dadosTelaVitoria + #277, #2847
    static dadosTelaVitoria + #278, #454
    static dadosTelaVitoria + #279, #2847
    static dadosTelaVitoria + #280, #455
    static dadosTelaVitoria + #281, #2847
    static dadosTelaVitoria + #282, #456
    static dadosTelaVitoria + #283, #2847
    static dadosTelaVitoria + #284, #457
    static dadosTelaVitoria + #285, #2847
    static dadosTelaVitoria + #286, #458
    static dadosTelaVitoria + #287, #2847
    static dadosTelaVitoria + #288, #459
    static dadosTelaVitoria + #289, #2847
    static dadosTelaVitoria + #290, #460
    static dadosTelaVitoria + #291, #2847
    static dadosTelaVitoria + #292, #461
    static dadosTelaVitoria + #293, #2847
    static dadosTelaVitoria + #294, #462
    static dadosTelaVitoria + #295, #2847
    static dadosTelaVitoria + #296, #463
    static dadosTelaVitoria + #297, #2847
    static dadosTelaVitoria + #298, #464
    static dadosTelaVitoria + #299, #2847
    static dadosTelaVitoria + #300, #465
    static dadosTelaVitoria + #301, #2847
    static dadosTelaVitoria + #302, #466
    static dadosTelaVitoria + #303, #2847
    static dadosTelaVitoria + #304, #469
    static dadosTelaVitoria + #305, #2816
    static dadosTelaVitoria + #306, #470
    static dadosTelaVitoria + #307, #2847
    static dadosTelaVitoria + #308, #471
    static dadosTelaVitoria + #309, #2847
    static dadosTelaVitoria + #310, #486
    static dadosTelaVitoria + #311, #2847
    static dadosTelaVitoria + #312, #487
    static dadosTelaVitoria + #313, #2847
    static dadosTelaVitoria + #314, #490
    static dadosTelaVitoria + #315, #2847
    static dadosTelaVitoria + #316, #491
    static dadosTelaVitoria + #317, #2847
    static dadosTelaVitoria + #318, #492
    static dadosTelaVitoria + #319, #2847
    static dadosTelaVitoria + #320, #493
    static dadosTelaVitoria + #321, #2847
    static dadosTelaVitoria + #322, #494
    static dadosTelaVitoria + #323, #2847
    static dadosTelaVitoria + #324, #495
    static dadosTelaVitoria + #325, #2847
    static dadosTelaVitoria + #326, #496
    static dadosTelaVitoria + #327, #2847
    static dadosTelaVitoria + #328, #497
    static dadosTelaVitoria + #329, #2847
    static dadosTelaVitoria + #330, #498
    static dadosTelaVitoria + #331, #2847
    static dadosTelaVitoria + #332, #499
    static dadosTelaVitoria + #333, #2847
    static dadosTelaVitoria + #334, #500
    static dadosTelaVitoria + #335, #2847
    static dadosTelaVitoria + #336, #501
    static dadosTelaVitoria + #337, #2847
    static dadosTelaVitoria + #338, #502
    static dadosTelaVitoria + #339, #2847
    static dadosTelaVitoria + #340, #503
    static dadosTelaVitoria + #341, #31
    static dadosTelaVitoria + #342, #504
    static dadosTelaVitoria + #343, #2847
    static dadosTelaVitoria + #344, #505
    static dadosTelaVitoria + #345, #2847
    static dadosTelaVitoria + #346, #506
    static dadosTelaVitoria + #347, #2847
    static dadosTelaVitoria + #348, #507
    static dadosTelaVitoria + #349, #2847
    static dadosTelaVitoria + #350, #508
    static dadosTelaVitoria + #351, #2816
    static dadosTelaVitoria + #352, #509
    static dadosTelaVitoria + #353, #2816
    static dadosTelaVitoria + #354, #510
    static dadosTelaVitoria + #355, #2847
    static dadosTelaVitoria + #356, #511
    static dadosTelaVitoria + #357, #2847
    static dadosTelaVitoria + #358, #527
    static dadosTelaVitoria + #359, #2847
    static dadosTelaVitoria + #360, #528
    static dadosTelaVitoria + #361, #2847
    static dadosTelaVitoria + #362, #529
    static dadosTelaVitoria + #363, #2847
    static dadosTelaVitoria + #364, #530
    static dadosTelaVitoria + #365, #2847
    static dadosTelaVitoria + #366, #532
    static dadosTelaVitoria + #367, #2847
    static dadosTelaVitoria + #368, #533
    static dadosTelaVitoria + #369, #2847
    static dadosTelaVitoria + #370, #534
    static dadosTelaVitoria + #371, #2847
    static dadosTelaVitoria + #372, #535
    static dadosTelaVitoria + #373, #2847
    static dadosTelaVitoria + #374, #536
    static dadosTelaVitoria + #375, #2847
    static dadosTelaVitoria + #376, #537
    static dadosTelaVitoria + #377, #2847
    static dadosTelaVitoria + #378, #538
    static dadosTelaVitoria + #379, #2847
    static dadosTelaVitoria + #380, #539
    static dadosTelaVitoria + #381, #2847
    static dadosTelaVitoria + #382, #540
    static dadosTelaVitoria + #383, #2847
    static dadosTelaVitoria + #384, #541
    static dadosTelaVitoria + #385, #2847
    static dadosTelaVitoria + #386, #542
    static dadosTelaVitoria + #387, #2847
    static dadosTelaVitoria + #388, #543
    static dadosTelaVitoria + #389, #2847
    static dadosTelaVitoria + #390, #544
    static dadosTelaVitoria + #391, #2847
    static dadosTelaVitoria + #392, #545
    static dadosTelaVitoria + #393, #2847
    static dadosTelaVitoria + #394, #546
    static dadosTelaVitoria + #395, #2816
    static dadosTelaVitoria + #396, #547
    static dadosTelaVitoria + #397, #2847
    static dadosTelaVitoria + #398, #548
    static dadosTelaVitoria + #399, #2847
    static dadosTelaVitoria + #400, #549
    static dadosTelaVitoria + #401, #2847
    static dadosTelaVitoria + #402, #550
    static dadosTelaVitoria + #403, #2847
    static dadosTelaVitoria + #404, #568
    static dadosTelaVitoria + #405, #2847
    static dadosTelaVitoria + #406, #569
    static dadosTelaVitoria + #407, #2847
    static dadosTelaVitoria + #408, #572
    static dadosTelaVitoria + #409, #2847
    static dadosTelaVitoria + #410, #573
    static dadosTelaVitoria + #411, #2847
    static dadosTelaVitoria + #412, #574
    static dadosTelaVitoria + #413, #2847
    static dadosTelaVitoria + #414, #575
    static dadosTelaVitoria + #415, #2847
    static dadosTelaVitoria + #416, #576
    static dadosTelaVitoria + #417, #2847
    static dadosTelaVitoria + #418, #577
    static dadosTelaVitoria + #419, #2847
    static dadosTelaVitoria + #420, #578
    static dadosTelaVitoria + #421, #2847
    static dadosTelaVitoria + #422, #579
    static dadosTelaVitoria + #423, #2847
    static dadosTelaVitoria + #424, #580
    static dadosTelaVitoria + #425, #2847
    static dadosTelaVitoria + #426, #581
    static dadosTelaVitoria + #427, #2847
    static dadosTelaVitoria + #428, #582
    static dadosTelaVitoria + #429, #2847
    static dadosTelaVitoria + #430, #583
    static dadosTelaVitoria + #431, #2847
    static dadosTelaVitoria + #432, #584
    static dadosTelaVitoria + #433, #2847
    static dadosTelaVitoria + #434, #585
    static dadosTelaVitoria + #435, #2847
    static dadosTelaVitoria + #436, #588
    static dadosTelaVitoria + #437, #2847
    static dadosTelaVitoria + #438, #589
    static dadosTelaVitoria + #439, #2847
    static dadosTelaVitoria + #440, #613
    static dadosTelaVitoria + #441, #2847
    static dadosTelaVitoria + #442, #614
    static dadosTelaVitoria + #443, #2847
    static dadosTelaVitoria + #444, #615
    static dadosTelaVitoria + #445, #2847
    static dadosTelaVitoria + #446, #616
    static dadosTelaVitoria + #447, #2847
    static dadosTelaVitoria + #448, #617
    static dadosTelaVitoria + #449, #2847
    static dadosTelaVitoria + #450, #618
    static dadosTelaVitoria + #451, #2847
    static dadosTelaVitoria + #452, #619
    static dadosTelaVitoria + #453, #2847
    static dadosTelaVitoria + #454, #620
    static dadosTelaVitoria + #455, #2847
    static dadosTelaVitoria + #456, #621
    static dadosTelaVitoria + #457, #543
    static dadosTelaVitoria + #458, #622
    static dadosTelaVitoria + #459, #2847
    static dadosTelaVitoria + #460, #623
    static dadosTelaVitoria + #461, #2847
    static dadosTelaVitoria + #462, #624
    static dadosTelaVitoria + #463, #2847
    static dadosTelaVitoria + #464, #654
    static dadosTelaVitoria + #465, #2847
    static dadosTelaVitoria + #466, #655
    static dadosTelaVitoria + #467, #2847
    static dadosTelaVitoria + #468, #656
    static dadosTelaVitoria + #469, #2847
    static dadosTelaVitoria + #470, #657
    static dadosTelaVitoria + #471, #2847
    static dadosTelaVitoria + #472, #658
    static dadosTelaVitoria + #473, #2847
    static dadosTelaVitoria + #474, #659
    static dadosTelaVitoria + #475, #2847
    static dadosTelaVitoria + #476, #660
    static dadosTelaVitoria + #477, #543
    static dadosTelaVitoria + #478, #661
    static dadosTelaVitoria + #479, #2847
    static dadosTelaVitoria + #480, #662
    static dadosTelaVitoria + #481, #2847
    static dadosTelaVitoria + #482, #663
    static dadosTelaVitoria + #483, #2847
    static dadosTelaVitoria + #484, #695
    static dadosTelaVitoria + #485, #2847
    static dadosTelaVitoria + #486, #696
    static dadosTelaVitoria + #487, #2847
    static dadosTelaVitoria + #488, #697
    static dadosTelaVitoria + #489, #2847
    static dadosTelaVitoria + #490, #698
    static dadosTelaVitoria + #491, #2847
    static dadosTelaVitoria + #492, #699
    static dadosTelaVitoria + #493, #2847
    static dadosTelaVitoria + #494, #700
    static dadosTelaVitoria + #495, #2847
    static dadosTelaVitoria + #496, #701
    static dadosTelaVitoria + #497, #2847
    static dadosTelaVitoria + #498, #702
    static dadosTelaVitoria + #499, #2847
    static dadosTelaVitoria + #500, #729
    static dadosTelaVitoria + #501, #543
    static dadosTelaVitoria + #502, #731
    static dadosTelaVitoria + #503, #543
    static dadosTelaVitoria + #504, #733
    static dadosTelaVitoria + #505, #543
    static dadosTelaVitoria + #506, #735
    static dadosTelaVitoria + #507, #543
    static dadosTelaVitoria + #508, #736
    static dadosTelaVitoria + #509, #543
    static dadosTelaVitoria + #510, #737
    static dadosTelaVitoria + #511, #543
    static dadosTelaVitoria + #512, #738
    static dadosTelaVitoria + #513, #2847
    static dadosTelaVitoria + #514, #739
    static dadosTelaVitoria + #515, #543
    static dadosTelaVitoria + #516, #740
    static dadosTelaVitoria + #517, #2847
    static dadosTelaVitoria + #518, #742
    static dadosTelaVitoria + #519, #543
    static dadosTelaVitoria + #520, #743
    static dadosTelaVitoria + #521, #543
    static dadosTelaVitoria + #522, #746
    static dadosTelaVitoria + #523, #543
    static dadosTelaVitoria + #524, #748
    static dadosTelaVitoria + #525, #512
    static dadosTelaVitoria + #526, #749
    static dadosTelaVitoria + #527, #543
    static dadosTelaVitoria + #528, #750
    static dadosTelaVitoria + #529, #512
    static dadosTelaVitoria + #530, #769
    static dadosTelaVitoria + #531, #543
    static dadosTelaVitoria + #532, #771
    static dadosTelaVitoria + #533, #543
    static dadosTelaVitoria + #534, #776
    static dadosTelaVitoria + #535, #543
    static dadosTelaVitoria + #536, #778
    static dadosTelaVitoria + #537, #543
    static dadosTelaVitoria + #538, #779
    static dadosTelaVitoria + #539, #2847
    static dadosTelaVitoria + #540, #780
    static dadosTelaVitoria + #541, #543
    static dadosTelaVitoria + #542, #782
    static dadosTelaVitoria + #543, #543
    static dadosTelaVitoria + #544, #784
    static dadosTelaVitoria + #545, #543
    static dadosTelaVitoria + #546, #788
    static dadosTelaVitoria + #547, #543
    static dadosTelaVitoria + #548, #790
    static dadosTelaVitoria + #549, #543
    static dadosTelaVitoria + #550, #809
    static dadosTelaVitoria + #551, #543
    static dadosTelaVitoria + #552, #811
    static dadosTelaVitoria + #553, #543
    static dadosTelaVitoria + #554, #813
    static dadosTelaVitoria + #555, #543
    static dadosTelaVitoria + #556, #816
    static dadosTelaVitoria + #557, #543
    static dadosTelaVitoria + #558, #818
    static dadosTelaVitoria + #559, #543
    static dadosTelaVitoria + #560, #819
    static dadosTelaVitoria + #561, #2847
    static dadosTelaVitoria + #562, #820
    static dadosTelaVitoria + #563, #543
    static dadosTelaVitoria + #564, #822
    static dadosTelaVitoria + #565, #543
    static dadosTelaVitoria + #566, #824
    static dadosTelaVitoria + #567, #543
    static dadosTelaVitoria + #568, #826
    static dadosTelaVitoria + #569, #543
    static dadosTelaVitoria + #570, #828
    static dadosTelaVitoria + #571, #543
    static dadosTelaVitoria + #572, #830
    static dadosTelaVitoria + #573, #543
    static dadosTelaVitoria + #574, #849
    static dadosTelaVitoria + #575, #543
    static dadosTelaVitoria + #576, #851
    static dadosTelaVitoria + #577, #543
    static dadosTelaVitoria + #578, #853
    static dadosTelaVitoria + #579, #543
    static dadosTelaVitoria + #580, #856
    static dadosTelaVitoria + #581, #543
    static dadosTelaVitoria + #582, #858
    static dadosTelaVitoria + #583, #543
    static dadosTelaVitoria + #584, #859
    static dadosTelaVitoria + #585, #2847
    static dadosTelaVitoria + #586, #860
    static dadosTelaVitoria + #587, #543
    static dadosTelaVitoria + #588, #862
    static dadosTelaVitoria + #589, #543
    static dadosTelaVitoria + #590, #863
    static dadosTelaVitoria + #591, #543
    static dadosTelaVitoria + #592, #866
    static dadosTelaVitoria + #593, #543
    static dadosTelaVitoria + #594, #868
    static dadosTelaVitoria + #595, #543
    static dadosTelaVitoria + #596, #869
    static dadosTelaVitoria + #597, #543
    static dadosTelaVitoria + #598, #870
    static dadosTelaVitoria + #599, #543
    static dadosTelaVitoria + #600, #889
    static dadosTelaVitoria + #601, #543
    static dadosTelaVitoria + #602, #891
    static dadosTelaVitoria + #603, #543
    static dadosTelaVitoria + #604, #893
    static dadosTelaVitoria + #605, #543
    static dadosTelaVitoria + #606, #896
    static dadosTelaVitoria + #607, #543
    static dadosTelaVitoria + #608, #898
    static dadosTelaVitoria + #609, #543
    static dadosTelaVitoria + #610, #899
    static dadosTelaVitoria + #611, #2847
    static dadosTelaVitoria + #612, #900
    static dadosTelaVitoria + #613, #543
    static dadosTelaVitoria + #614, #902
    static dadosTelaVitoria + #615, #543
    static dadosTelaVitoria + #616, #904
    static dadosTelaVitoria + #617, #543
    static dadosTelaVitoria + #618, #906
    static dadosTelaVitoria + #619, #543
    static dadosTelaVitoria + #620, #908
    static dadosTelaVitoria + #621, #543
    static dadosTelaVitoria + #622, #910
    static dadosTelaVitoria + #623, #543
    static dadosTelaVitoria + #624, #929
    static dadosTelaVitoria + #625, #543
    static dadosTelaVitoria + #626, #931
    static dadosTelaVitoria + #627, #543
    static dadosTelaVitoria + #628, #933
    static dadosTelaVitoria + #629, #543
    static dadosTelaVitoria + #630, #936
    static dadosTelaVitoria + #631, #543
    static dadosTelaVitoria + #632, #938
    static dadosTelaVitoria + #633, #543
    static dadosTelaVitoria + #634, #939
    static dadosTelaVitoria + #635, #2847
    static dadosTelaVitoria + #636, #940
    static dadosTelaVitoria + #637, #543
    static dadosTelaVitoria + #638, #942
    static dadosTelaVitoria + #639, #543
    static dadosTelaVitoria + #640, #944
    static dadosTelaVitoria + #641, #543
    static dadosTelaVitoria + #642, #946
    static dadosTelaVitoria + #643, #543
    static dadosTelaVitoria + #644, #948
    static dadosTelaVitoria + #645, #543
    static dadosTelaVitoria + #646, #950
    static dadosTelaVitoria + #647, #543
    static dadosTelaVitoria + #648, #970
    static dadosTelaVitoria + #649, #543
    static dadosTelaVitoria + #650, #973
    static dadosTelaVitoria + #651, #543
    static dadosTelaVitoria + #652, #976
    static dadosTelaVitoria + #653, #543
    static dadosTelaVitoria + #654, #978
    static dadosTelaVitoria + #655, #2847
    static dadosTelaVitoria + #656, #979
    static dadosTelaVitoria + #657, #543
    static dadosTelaVitoria + #658, #982
    static dadosTelaVitoria + #659, #543
    static dadosTelaVitoria + #660, #984
    static dadosTelaVitoria + #661, #543
    static dadosTelaVitoria + #662, #986
    static dadosTelaVitoria + #663, #543
    static dadosTelaVitoria + #664, #988
    static dadosTelaVitoria + #665, #543
    static dadosTelaVitoria + #666, #990
    static dadosTelaVitoria + #667, #543
    static dadosTelaVitoria + #668, #1016
    static dadosTelaVitoria + #669, #287
    static dadosTelaVitoria + #670, #1017
    static dadosTelaVitoria + #671, #287
    static dadosTelaVitoria + #672, #1018
    static dadosTelaVitoria + #673, #287
    static dadosTelaVitoria + #674, #1019
    static dadosTelaVitoria + #675, #287
    static dadosTelaVitoria + #676, #1020
    static dadosTelaVitoria + #677, #287
    static dadosTelaVitoria + #678, #1021
    static dadosTelaVitoria + #679, #287
    static dadosTelaVitoria + #680, #1055
    static dadosTelaVitoria + #681, #287
    static dadosTelaVitoria + #682, #1056
    static dadosTelaVitoria + #683, #287
    static dadosTelaVitoria + #684, #1057
    static dadosTelaVitoria + #685, #287
    static dadosTelaVitoria + #686, #1058
    static dadosTelaVitoria + #687, #287
    static dadosTelaVitoria + #688, #1059
    static dadosTelaVitoria + #689, #287
    static dadosTelaVitoria + #690, #1060
    static dadosTelaVitoria + #691, #287
    static dadosTelaVitoria + #692, #1061
    static dadosTelaVitoria + #693, #287
    static dadosTelaVitoria + #694, #1062
    static dadosTelaVitoria + #695, #287
    static dadosTelaVitoria + #696, #1083
    static dadosTelaVitoria + #697, #2304
    static dadosTelaVitoria + #698, #1084
    static dadosTelaVitoria + #699, #2304
    static dadosTelaVitoria + #700, #1085
    static dadosTelaVitoria + #701, #2304
    static dadosTelaVitoria + #702, #1086
    static dadosTelaVitoria + #703, #82
    static dadosTelaVitoria + #704, #1087
    static dadosTelaVitoria + #705, #2304
    static dadosTelaVitoria + #706, #1088
    static dadosTelaVitoria + #707, #45
    static dadosTelaVitoria + #708, #1089
    static dadosTelaVitoria + #709, #2304
    static dadosTelaVitoria + #710, #1090
    static dadosTelaVitoria + #711, #74
    static dadosTelaVitoria + #712, #1091
    static dadosTelaVitoria + #713, #79
    static dadosTelaVitoria + #714, #1092
    static dadosTelaVitoria + #715, #71
    static dadosTelaVitoria + #716, #1093
    static dadosTelaVitoria + #717, #65
    static dadosTelaVitoria + #718, #1094
    static dadosTelaVitoria + #719, #82
    static dadosTelaVitoria + #720, #1095
    static dadosTelaVitoria + #721, #2304
    static dadosTelaVitoria + #722, #1096
    static dadosTelaVitoria + #723, #78
    static dadosTelaVitoria + #724, #1097
    static dadosTelaVitoria + #725, #79
    static dadosTelaVitoria + #726, #1098
    static dadosTelaVitoria + #727, #86
    static dadosTelaVitoria + #728, #1099
    static dadosTelaVitoria + #729, #65
    static dadosTelaVitoria + #730, #1100
    static dadosTelaVitoria + #731, #77
    static dadosTelaVitoria + #732, #1101
    static dadosTelaVitoria + #733, #69
    static dadosTelaVitoria + #734, #1102
    static dadosTelaVitoria + #735, #78
    static dadosTelaVitoria + #736, #1103
    static dadosTelaVitoria + #737, #84
    static dadosTelaVitoria + #738, #1104
    static dadosTelaVitoria + #739, #69
    static dadosTelaVitoria + #740, #1105
    static dadosTelaVitoria + #741, #2304
    static dadosTelaVitoria + #742, #1106
    static dadosTelaVitoria + #743, #81
    static dadosTelaVitoria + #744, #1107
    static dadosTelaVitoria + #745, #2304
    static dadosTelaVitoria + #746, #1108
    static dadosTelaVitoria + #747, #45
    static dadosTelaVitoria + #748, #1109
    static dadosTelaVitoria + #749, #2304
    static dadosTelaVitoria + #750, #1110
    static dadosTelaVitoria + #751, #83
    static dadosTelaVitoria + #752, #1111
    static dadosTelaVitoria + #753, #65
    static dadosTelaVitoria + #754, #1112
    static dadosTelaVitoria + #755, #73
    static dadosTelaVitoria + #756, #1113
    static dadosTelaVitoria + #757, #82
    static dadosTelaVitoria + #758, #1150
    static dadosTelaVitoria + #759, #2304
    static dadosTelaVitoria + #760, #65534

; ----------------------------------------------------------------
; ROTULO: imprimeTelaVitoriaPersonalizada
; FINALIDADE: Envia o endereco da arte de vitoria compactada para a rotina compartilhada de desenho.
; ----------------------------------------------------------------
imprimeTelaVitoriaPersonalizada:
    ; Empilha R0 para preservar seu valor durante esta rotina.
    PUSH R0
    ; Carrega em R0 endereco de memoria do simbolo dadosTelaVitoria; LOADN nao consulta a memoria nesse instante.
    LOADN R0, #dadosTelaVitoria
    ; Chama a sub-rotina desenhaTelaCompacta; endereco de retorno vai para a pilha.
    CALL desenhaTelaCompacta
    ; Recupera R0 da pilha, na ordem inversa dos PUSH.
    POP R0
    ; Retorna a sub-rotina chamadora usando o endereco salvo na pilha.
    RTS
