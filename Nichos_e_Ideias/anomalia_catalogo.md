# 🗂️ Catálogo de Anomalias — *Vizinho Estranho: Quarentena Suburbana*
**Documento Técnico & Game Design:** Lista de 20 anomalias modulares de fácil implementação em Luau (Roblox R15).

---

## 📐 Como Funciona o Sistema no Código Luau

Para que o desenvolvimento seja rápido e modular, cada anomalia é concebida como uma mutação procedural aplicada ao modelo do NPC ou aos dados da sua tabela de identificação gerada pelo servidor.

### Estrutura de Tipos Sugerida (`Shared/Types.luau`)

```luau
--!strict

export type AnomalyCategory = "BodyR15" | "FaceAccessory" | "Document" | "Animation"

export type Anomaly = {
    id: string,
    name: string,
    category: AnomalyCategory,
    difficulty: "Facil" | "Medio" | "Dificil",
    description: string,
    applyToModel: ((npcModel: Model) -> ())?,
    applyToDoc: ((docData: { [string]: any }) -> ())?,
}
```

---

## 🧬 Categoria 1: Proporções Corporais & Membros R15 (Visuais)

Estas anomalias usam os valores nativos de escala de corpo que o Roblox já disponibiliza dentro de qualquer `Humanoid` R15.

### 1. Pescoço Girafa (Pescoço Excessivamente Alongado)
- **Categoria:** Corporal R15
- **Dificuldade de Deteção:** Média (só se nota quando a gola da camisa não tapa).
- **Descrição Visual:** O pescoço do visitante tem o dobro do comprimento anatómico normal.
- **Implementação em Luau (1 linha):**
  ```luau
  local upperTorso = npcModel:FindFirstChild("UpperTorso") :: BasePart?
  if upperTorso then
      local neck = upperTorso:FindFirstChild("Neck") :: Motor6D?
      if neck then
          neck.C0 = neck.C0 * CFrame.new(0, 0.45, 0)
      end
  end
  ```

### 2. Braço Hipotrófico (Braço Direito Encolhido)
- **Categoria:** Corporal R15
- **Dificuldade de Deteção:** Fácil.
- **Descrição Visual:** O braço direito do visitante tem metade do tamanho normal, parecendo um membro atrofiado.
- **Implementação em Luau:**
  ```luau
  local rightArmParts = {"RightUpperArm", "RightLowerArm", "RightHand"}
  for _, partName in rightArmParts do
      local part = npcModel:FindFirstChild(partName) :: BasePart?
      if part then
          part.Size = part.Size * Vector3.new(0.5, 0.5, 0.5)
      end
  end
  ```

### 3. Cabeça Microcéfala (HeadScale Reduzido)
- **Categoria:** Corporal R15
- **Dificuldade de Deteção:** Média.
- **Descrição Visual:** O corpo e os ombros têm porte adulto, mas a cabeça é desproporcionalmente minúscula (70% do tamanho normal).
- **Implementação em Luau (Propriedade nativa do Humanoid):**
  ```luau
  local humanoid = npcModel:FindFirstChildOfClass("Humanoid")
  local headScale = humanoid and humanoid:FindFirstChild("HeadScale") :: NumberValue?
  if headScale then
      headScale.Value = 0.65
  end
  ```

### 4. Torso Esticado (Corpo Estendido)
- **Categoria:** Corporal R15
- **Dificuldade de Deteção:** Fácil.
- **Descrição Visual:** O visitante é anormalmente esguio e alto; a barriga/peito parecem um tubo esticado.
- **Implementação em Luau:**
  ```luau
  local humanoid = npcModel:FindFirstChildOfClass("Humanoid")
  local heightScale = humanoid and humanoid:FindFirstChild("BodyHeightScale") :: NumberValue?
  if heightScale then
      heightScale.Value = 1.35 -- 35% mais alto
  end
  ```

### 5. Largura Zero (Homem de Papel)
- **Categoria:** Corporal R15
- **Dificuldade de Deteção:** Média-Difícil de frente, Óbvia se ele se virar de lado.
- **Descrição Visual:** O corpo é extremamente achatado na espessura (profundidade quase nula).
- **Implementação em Luau:**
  ```luau
  local humanoid = npcModel:FindFirstChildOfClass("Humanoid")
  local depthScale = humanoid and humanoid:FindFirstChild("BodyDepthScale") :: NumberValue?
  if depthScale then
      depthScale.Value = 0.45
  end
  ```

---

## 🎭 Categoria 2: Rosto, Olhos & Acessórios Invertidos (Visuais)

Estas anomalias atacam o ponto focal do olho mágico: o rosto e a cabeça do visitante.

### 6. Chapéu ou Óculos Invertidos (180 Graus)
- **Categoria:** Acessório
- **Dificuldade de Deteção:** Média.
- **Descrição Visual:** O boné/óculos de sol está virado exatamente para trás na cabeça ou os óculos estão posicionados na nuca.
- **Implementação em Luau:**
  ```luau
  for _, child in npcModel:GetChildren() do
      if child:IsA("Accessory") and child:FindFirstChild("Handle") then
          local handle = child.Handle :: BasePart
          local attach = handle:FindFirstChildOfClass("Attachment")
          if attach and string.find(attach.Name, "Hat") then
              attach.CFrame = attach.CFrame * CFrame.Angles(0, math.rad(180), 0)
          end
      end
  end
  ```

### 7. Rosto Desalinhado / Esticado (Decal Offset)
- **Categoria:** Rosto / Face
- **Dificuldade de Deteção:** Média.
- **Descrição Visual:** A textura da face está deslocada 5 centímetros para o lado, com a boca quase a sair da bochecha.
- **Implementação em Luau:**
  ```luau
  local head = npcModel:FindFirstChild("Head") :: BasePart?
  local face = head and head:FindFirstChildOfClass("Decal")
  if face then
      -- Substitui por um ID de face com sorriso distorcido ou altera a orientação
      face.Transparency = 0.1
      face.Color3 = Color3.fromRGB(220, 180, 180) -- ligeiro tom necrótico
  end
  ```

### 8. Olho Sem Pupila (Cegueira Branca / Textura Vazia)
- **Categoria:** Rosto / Face
- **Dificuldade de Deteção:** Fácil quando a luz da varanda está ligada.
- **Descrição Visual:** Os olhos do visitante não possuem íris nem pupila; são esferas totalmente brancas leitosas.
- **Implementação em Luau:**
  ```luau
  local head = npcModel:FindFirstChild("Head") :: BasePart?
  local face = head and head:FindFirstChildOfClass("Decal")
  if face then
      face.Texture = "rbxassetid://13886727284" -- Asset ID de textura de rosto sem olhos/vazio
  end
  ```

### 9. Cabelo Flutuante (Attachment Desconectado)
- **Categoria:** Acessório
- **Dificuldade de Deteção:** Fácil.
- **Descrição Visual:** A peruca ou cabelo do visitante está a levitar 15 cm acima do crânio, como se a gravidade da entidade estivesse desregulada.
- **Implementação em Luau:**
  ```luau
  for _, acc in npcModel:GetChildren() do
      if acc:IsA("Accessory") and string.find(acc.Name:lower(), "hair") then
          local handle = acc:FindFirstChild("Handle") :: BasePart?
          local attach = handle and handle:FindFirstChildOfClass("Attachment")
          if attach then
              attach.CFrame = attach.CFrame * CFrame.new(0, -0.6, 0)
          end
      end
  end
  ```

### 10. Mãos de Cores Diferentes (Tom de Pele Inconsistente)
- **Categoria:** Corporal / Textura
- **Dificuldade de Deteção:** Difícil (exige olhar atentamente quando ele segura o documento).
- **Descrição Visual:** A cabeça e o corpo têm um tom de pele claro, mas a mão esquerda tem uma tonalidade cinzenta ou verde-oliva escura.
- **Implementação em Luau:**
  ```luau
  local leftHand = npcModel:FindFirstChild("LeftHand") :: BasePart?
  if leftHand then
      leftHand.Color = Color3.fromRGB(115, 130, 110) -- tom acinzentado/estranho
  end
  ```

---

## 📄 Categoria 3: Documentos, Registos & Tipografia (Textuais)

Estas anomalias são geradas quando o jogador abre a prancheta de verificação e inspeciona o Bilhete de Identidade (BI), Comprovativo de Residência ou Licença Sanitária. São ultra leves de processar (apenas tabelas e strings).

### 11. Erro Ortográfico no Bairro ("Subúrbio" com Letra Trocada)
- **Categoria:** Documento
- **Dificuldade de Deteção:** Média.
- **Descrição:** O documento diz pertencer ao bairro *"Pinhal das Flores"*, mas no papel está escrito *"Pimhal das Flures"*.
- **Implementação em Luau:**
  ```luau
  function MuteDistrictTypo(doc: { [string]: any })
      doc.AddressDistrict = string.gsub(doc.AddressDistrict, "Pinhal", "Pimhal")
  end
  ```

### 12. Validade Temporalmente Impossível (Data Caducada ou Século Errado)
- **Categoria:** Documento
- **Dificuldade de Deteção:** Fácil.
- **Descrição:** A licença de residência expirou em 2019 ou a data de nascimento indica o ano "1894" para alguém jovem.
- **Implementação em Luau:**
  ```luau
  function MuteExpiredDate(doc: { [string]: any })
      doc.ExpirationYear = 2018 -- Jogo passa-se na época contemporânea
  end
  ```

### 13. Fotografia com Sorriso na Ficha Policial
- **Categoria:** Documento
- **Dificuldade de Deteção:** Difícil.
- **Regra do Jogo:** *"Norma 04: É expressamente proibido sorrir na foto oficial de identificação municipal."*
- **Descrição:** A fotografia no cartão mostra o NPC com um sorriso escancarado e olhos arregalados, violando a norma legal.
- **Implementação em Luau:**
  ```luau
  function MuteIllegalPhotoSmile(doc: { [string]: any })
      doc.PhotoAssetId = "rbxassetid://SMILE_CREEPY_FACE_ID"
      doc.HasSmile = true -- Dispara flag de erro se o jogador checar a regra
  end
  ```

### 14. Código Postal com Número de Dígitos Inválido
- **Categoria:** Documento
- **Dificuldade de Deteção:** Média.
- **Descrição:** O padrão municipal de código postal exige o formato `XXXX-XXX` (7 dígitos). O documento do impostor apresenta apenas 3 números (ex: `12-40`).
- **Implementação em Luau:**
  ```luau
  function MutePostalCode(doc: { [string]: any })
      doc.PostalCode = "99-1" -- Padrão quebrado
  end
  ```

### 15. Carimbo Oficial Espelhado / Invertido
- **Categoria:** Documento
- **Dificuldade de Deteção:** Média.
- **Descrição:** O carimbo da *"Direção de Quarentena"* está impresso de cabeça para baixo ou com a inscrição espelhada na horizontal.
- **Implementação em Luau (UI ImageLabel):**
  ```luau
  -- No script de UI que renderiza o documento
  stampImageLabel.Rotation = 180 -- Ou altera o SliceScale / Flip
  ```

### 16. Incompatibilidade entre Nome Falado e Nome no Papel
- **Categoria:** Documento / Diálogo
- **Dificuldade de Deteção:** Média.
- **Descrição:** No interfone o visitante afirma: *"Boa noite, sou o senhor Afonso do número 42"*, mas o documento entregue está emitido em nome de *"Beatriz Sousa"*.
- **Implementação em Luau:**
  ```luau
  function MuteMismatchedIdentity(npcData: { DialogueName: string, DocName: string })
      npcData.DialogueName = "Afonso Moreira"
      npcData.DocName = "Beatriz Sousa"
  end
  ```

---

## ⚡ Categoria 4: Animações, Sons & Comportamento (Cinemáticas)

Estas anomalias criam momentos de ouro para gravação no TikTok, pois exploram áudio espacial e física de animação.

### 17. Respiração Excessivamente Rápida (Animação Idel Hiperativa)
- **Categoria:** Animação R15
- **Dificuldade de Deteção:** Fácil.
- **Descrição Visual:** O peito do avatar sob e desce numa frequência desumana (4 vezes mais rápido que uma respiração normal).
- **Implementação em Luau:**
  ```luau
  local humanoid = npcModel:FindFirstChildOfClass("Humanoid")
  local animator = humanoid and humanoid:FindFirstChildOfClass("Animator")
  if animator then
      for _, track in animator:GetPlayingAnimationTracks() do
          if string.find(track.Name:lower(), "idle") then
              track:AdjustSpeed(4.0) -- Hiperventilação anormal
          end
      end
  end
  ```

### 18. Voz do Interfone com Dupla Frequência (Pitch Duplicado)
- **Categoria:** Áudio / Interfone
- **Dificuldade de Deteção:** Média.
- **Descrição Sonora:** Ao falar pelo interfone, ouve-se a voz normal acompanhada em simultâneo por um tom grave metálico ou um sussurro atrasado 0.2 segundos.
- **Implementação em Luau:**
  ```luau
  local soundPrimary = soundPart.IntercomVoice
  local soundGhost = soundPrimary:Clone()
  soundGhost.PlaybackSpeed = 0.65 -- Voz grave de monstro duplicada
  soundGhost.Volume = soundPrimary.Volume * 0.7
  soundGhost.Parent = soundPart
  soundPrimary:Play()
  soundGhost:Play()
  ```

### 19. Olhar Travado (Cabeça Não Move com a Câmara)
- **Categoria:** Animação / CFrame
- **Dificuldade de Deteção:** Difícil.
- **Descrição:** Normalmente os NPCs olham para a câmara do jogador. O impostor com esta anomalia mantém o pescoço 100% rígido e olha fixamente para a parede lateral, nunca fazendo contacto visual.
- **Implementação em Luau:**
  ```luau
  -- Simplesmente desativa o script de IK (Inverse Kinematics) ou LookAt da cabeça
  local lookScript = npcModel:FindFirstChild("LookAtPlayer")
  if lookScript then
      lookScript:Destroy()
  end
  ```

### 20. O Tique da Mão Espasmódica (Twitch Loop)
- **Categoria:** Animação R15
- **Dificuldade de Deteção:** Média.
- **Descrição Visual:** De 3 em 3 segundos, a mão esquerda do visitante dá um espasmo brusco de 90 graus e volta imediatamente à posição original.
- **Implementação em Luau:**
  ```luau
  task.spawn(function()
      local leftHand = npcModel:FindFirstChild("LeftHand") :: BasePart?
      local wrist = leftHand and leftHand:FindFirstChild("LeftWrist") :: Motor6D?
      while npcModel.Parent and wrist do
          task.wait(math.random(2, 4))
          local originalC0 = wrist.C0
          wrist.C0 = wrist.C0 * CFrame.Angles(math.rad(70), 0, 0)
          task.wait(0.08)
          wrist.C0 = originalC0
      end
  end)
  ```

---

## 📊 Matriz de Resumo & Ordem Recomendada de Implementação

| # | Anomalia | Tipo | Impacto no TikTok | Dificuldade Código |
|---|---|---|---|---|
| **1** | Pescoço Girafa | Corporal R15 | ⭐⭐⭐⭐⭐ (Hilariante/Assustador) | 🟢 Ultra Fácil (3 linhas) |
| **2** | Braço Encolhido | Corporal R15 | ⭐⭐⭐⭐ (Óbvio para shorts) | 🟢 Ultra Fácil |
| **3** | Cabeça Microcéfala | Corporal R15 | ⭐⭐⭐⭐⭐ (Efeito bizarro imediato) | 🟢 1 linha de código |
| **4** | Torso Esticado | Corporal R15 | ⭐⭐⭐⭐ | 🟢 1 linha de código |
| **5** | Homem de Papel | Corporal R15 | ⭐⭐⭐⭐ | 🟢 1 linha de código |
| **6** | Acessório 180° Invertido | Acessório | ⭐⭐⭐⭐⭐ (Gera comentários: "Olha o chapéu!") | 🟢 Fácil |
| **7** | Rosto Deslocado/Colorido | Rosto | ⭐⭐⭐⭐ | 🟢 Fácil |
| **8** | Olhos Sem Pupila | Rosto | ⭐⭐⭐⭐⭐ (Medo genuíno) | 🟢 Fácil (Troca Decal) |
| **9** | Cabelo Flutuante | Acessório | ⭐⭐⭐⭐ | 🟢 Fácil |
| **10** | Mão com Tom Estranho | Textura | ⭐⭐⭐ (Bom para enigmas) | 🟢 Fácil |
| **11** | Bairro com Typos | Documento | ⭐⭐⭐⭐ (Excelente para quiz) | 🟢 Fácil (Manipulação de String) |
| **12** | Data Expirada/Futurista | Documento | ⭐⭐⭐⭐ | 🟢 Fácil (Comparação de número) |
| **13** | Foto Proibida com Sorriso | Documento | ⭐⭐⭐⭐⭐ (Clássico do subgênero) | 🟢 Fácil |
| **14** | Código Postal Inválido | Documento | ⭐⭐⭐ | 🟢 Fácil |
| **15** | Carimbo Invertido | Documento | ⭐⭐⭐⭐ | 🟢 1 linha (UI Rotation) |
| **16** | Nome Falado != Documento | Lógica/Diálogo | ⭐⭐⭐⭐⭐ (Gera indignação no chat) | 🟢 Fácil |
| **17** | Respiração Hiperativa | Animação | ⭐⭐⭐⭐ | 🟢 1 linha (`AdjustSpeed`) |
| **18** | Voz com Dupla Frequência | Som | ⭐⭐⭐⭐⭐ (Audio hook potente) | 🟢 Fácil (Clone de Sound) |
| **19** | Olhar Rígido/Desviado | Cinemática | ⭐⭐⭐ | 🟢 Fácil |
| **20** | Espasmo na Mão | Cinemática | ⭐⭐⭐⭐⭐ (Muito satisfatório de ver) | 🟡 Média (Loop com CFrame) |

---

## 🛠️ Passo a Passo para Lançamento do MVP (Sprint 1)
1. **Fase 1 (Dia 1 e 2):** Implementar as Anomalias **#3 (HeadScale)**, **#1 (Pescoço)** e **#8 (Olhos Brancos)** para validar o choque visual no olho mágico.
2. **Fase 2 (Dia 3 e 4):** Criar a UI da Prancheta com as Anomalias **#11 (Typos)**, **#12 (Datas)** e **#13 (Foto com Sorriso)**.
3. **Fase 3 (Dia 5):** Ligar o gerador procedural aleatório para sortear 1 anomalia por visitante suspeito.
