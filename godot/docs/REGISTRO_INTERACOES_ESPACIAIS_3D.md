# Registro de interações espaciais 3D

O RegistroInteracoesEspaciais3D mantém no servidor os alvos que podem receber interação no mundo 3D. O Viajante da Clareira já utiliza esse registro no fluxo real de consulta e ação de missões; seu alvo é registrado sob demanda com posição calculada pela altura autoritativa do terreno.

## Tipos aceitos

- npc
- porta
- comerciante
- recurso
- bau

Cada alvo possui ID estável, tipo, região, posição Vector3, alcance de interação e metadados. O registro rejeita IDs duplicados, tipos desconhecidos, posições não finitas e alcances fora de 0–12 metros.

## Segurança

- Criar, atualizar e remover alvos somente na autoridade do servidor.
- O cliente solicita interação pelo ID, nunca fornece a posição do alvo.
- pode_interagir exige snapshot espacial completo e válido.
- Região e distância euclidiana em X/Y/Z são verificadas pelo contrato compartilhado.
- O registro não substitui autorização de missão, inventário, propriedade ou estado do alvo; cada sistema de domínio ainda deve validar suas próprias regras.
- Visibilidade/linha de visão e bloqueio por geometria ficam para a próxima camada, usando consulta física 3D no servidor.

## Ciclo de vida

Registrar alvos quando a região/entidade entra no estado ativo; atualizar posição/região em movimentações e transições; remover quando entidade é destruída ou descarregada. Não manter alvos de regiões descarregadas como interativos.
