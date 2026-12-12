---
name: test-gate
description: Definição de pronto baseada em testes automatizados. A tarefa só termina quando os testes afetados passam; bug ganha teste de regressão antes da correção. Use em toda tarefa que mexe em código, e quando o usuário disser "test-gate", "roda os testes", "só termina com teste verde", "escreve o teste primeiro".
compatibility: claude, codex, opencode, gemini
---

# Test Gate

## Purpose

Trocar o agente revisor (caro: precisa reler todo o código) por testes automatizados (baratos: só a
saída do erro volta para o modelo). Quem diz se a tarefa está pronta é a suíte, não a opinião do agente.

## Rules

- Bug: primeiro escreva um teste que falha reproduzindo o bug. Depois corrija. Depois veja ele passar.
- Feature: o comportamento novo precisa de pelo menos um teste.
- Nunca apague, pule (`skip`, `only`, `xit`), comente ou afrouxe asserção para o teste passar.
  Se o teste está errado, explique por quê no resultado e peça confirmação.
- Rode os testes afetados, não a suíte inteira, a menos que o usuário peça ou a mudança seja transversal.
- Use `rtk` para rodar testes quando disponível (`rtk test <comando>`), para só as falhas voltarem.
- Máximo de 3 tentativas de correção no mesmo erro. Na terceira falha, pare e reporte `bloqueado`
  com o erro e a sua hipótese.
- Teste que depende de rede, serviço externo ou dado de produção precisa de mock. Se não houver, avise.

## Process

1. Descubra o comando de teste do projeto, nesta ordem:
   `package.json` (scripts `test`), `Makefile` (`make test`), `pyproject.toml`/`pytest.ini` (`pytest`),
   `Cargo.toml` (`cargo test`), `go.mod` (`go test ./...`), `*.csproj` (`dotnet test`), `composer.json`.
   Se o `AGENTS.md` do projeto define o comando, ele vence.
2. Rode os testes afetados **antes** de mudar, para saber o estado inicial. Se já estavam vermelhos,
   registre isso e não assuma a culpa por eles.
3. Escreva o teste (bug ou feature), implemente, rode de novo.
4. Se houver lint ou typecheck configurado e for rápido, rode também nos arquivos alterados.
5. Se o projeto não tem nenhum teste, crie um teste mínimo para o que você mudou quando houver framework
   instalado; senão, reporte `sem-testes` e não declare sucesso total.

## Output

Termine com:

```
testes: passou | falhou | sem-testes
comando: <comando exato>
antes: <verde | vermelho (quais)>
depois: <N passaram, M falharam>
novos testes: <arquivos>
```
