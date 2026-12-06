# Pandemic Crysis

Jogo de triagem hospitalar feito em Godot 4.

## Fechamento do jogo: o que mudou

**Economia**
- A meta diária agora conta diagnósticos corretos, não pacientes atendidos.
- Recompensas menores, exame a R$ 30, multa de erro = R$ 40 + 80% da recompensa da doença, manutenção crescente por semana (120 / 180 / 260 / 380).
- Existe um teto oculto de pacientes por dia (meta + folga).
- Três dias seguidos sem cumprir a meta interditam o hospital.

**Campanha de 28 dias**
- A semana 4 virou a pandemia: doença da crise sorteada a cada campanha, tempo limite por paciente e meta maior.
- A doença da crise (Sarampo, Tuberculose ou Ebola) aparece rara na semana 2, forte na 3 e domina a 4. Boletim no dia 1 de cada semana.
- Doenças entram em ritmo 3 / 6 / 8 / 10.

**Atendimento**
- O paciente relata de 1 até (total - 2) sintomas, e pode relatar um sintoma "ruído" sem relação com doença nenhuma.
- Exame (E) revela mais um sintoma.
- Doenças graves exigem internação e ocupam um leito por alguns dias. Sem leito, o paciente é transferido e a recompensa cai pela metade.

**Manual e Caderno de Casos**
- O manual explica as regras, sem listar sintomas.
- O Caderno de Casos guarda só os sintomas que você já observou em cada doença atendida (nunca a lista completa), mais uma nota educativa sem sintomas.
- O relatório do dia permite pular a loja e ir direto para o próximo dia.

**Upgrades**
- Ampliar Leitos: 4 até 10 leitos (3 níveis).
- Treinar Funcionários (3 níveis): leitos liberam 1 dia antes por nível e +6 s por paciente na pandemia.
- Modernizar Terminal: +1 sintoma revelado por ficha.

**Finais**
- Falência, interdição, e 3 finais de campanha (Excelente, Bom, Amargo) por precisão geral e na pandemia.

**Extras**
- Seleção de dificuldade (Fácil / Normal / Difícil), tela de Configurações (volume, tela cheia), efeitos sonoros gerados por código.
- Save por fase (triagem ou loja), salvo a cada paciente.
- Carregamento das doenças compatível com exportação (`.tres.remap`).
- Removidos arquivos de teste e comentários soltos.

## Para testar
Abra `pandemic-crysis/project.godot` no Godot 4.x (Project > Reload se pedir reimportação) e rode.
