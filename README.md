# Sistema de loja para Roblox

Loja com moedas, inventário e salvamento de dados, escrita em Luau com tipagem estrita. O servidor confere cada compra, então mexer no cliente não dá item nem moeda de graça.

## O que ele faz

- O jogador ganha moedas por minuto de jogo e compra itens na loja
- Cada item tem preço e quantidade máxima
- Moedas e inventário ficam salvos no DataStore
- Interface criada por código, sem precisar montar nada no Studio

## Como rodar

1. Instale o [Rojo](https://rojo.space) e o plugin dele no Roblox Studio.
2. Na pasta do projeto, rode `rojo serve`.
3. No Studio, abra um jogo vazio, conecte pelo plugin e aperte Play.

Para testar o salvamento, publique o jogo e ligue **Enable Studio Access to API Services** nas configurações de segurança do jogo. Sem isso a loja funciona, mas não salva.

Itens, preços e limites ficam em `src/shared/Config.luau`.

## Como funciona

| Arquivo | Função |
| --- | --- |
| `src/shared/Logica.luau` | Regras de compra. Não usa nada do Roblox, então dá para testar fora do Studio |
| `src/shared/Config.luau` | Catálogo e ajustes |
| `src/server/init.server.luau` | Recebe os pedidos e avisa o cliente quando algo muda |
| `src/server/Dados.luau` | Carrega e salva, tentando de novo quando o DataStore falha |
| `src/server/LimiteDePedidos.luau` | Limita quantos pedidos cada jogador pode mandar |
| `src/client/init.client.luau` | Interface |

## Segurança

- O cliente manda só o id do item e a quantidade. Preço e saldo vêm do servidor.
- Quantidade negativa, quebrada, infinita, `NaN` ou de outro tipo é recusada.
- Se os dados não carregam, o jogador é desconectado, para não salvar um progresso vazio por cima do real.

## Testes

Com o [Luau](https://github.com/luau-lang/luau/releases) instalado:

```bash
luau tests/logica.luau
```

## Limites

- Não há trava de sessão: se o jogador entrar em dois servidores quase ao mesmo tempo, o último a salvar vence.
- Não vende nada por Robux.
- Os itens ficam no inventário, mas ainda não têm efeito no jogo.
