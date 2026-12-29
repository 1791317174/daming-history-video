param(
  [Parameter(Mandatory = $true)][string]$Path
)
# 通用分镜表校验脚本（Windows PowerShell 5.1+）
# 用法：powershell -NoProfile -ExecutionPolicy Bypass -File check_storyboard.ps1 -Path "你的分镜表.csv"
# 退出码：0 = 通过（可带提醒）；1 = 有错误；2 = 文件/表头问题

[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
$ErrorActionPreference = 'Stop'

if (-not (Test-Path -LiteralPath $Path)) {
  Write-Output ("[错误] 找不到文件：" + $Path)
  exit 2
}
$full = (Resolve-Path -LiteralPath $Path).Path

$required = @(
  '镜号','起止时间码','时长(s)','对应旁白（全文）','章节条','关键词大字',
  '景别','机位（高度/角度）','焦段(mm)','光圈','景深（焦点与虚化）','运镜（一镜一动）',
  '前景','主体','背景',
  '光线（光源/方向/软硬/阴影）','时辰与天气','空气与生活痕迹',
  '主体表演（动作/姿态/表情/朝向/速度）',
  '人物固定（角色锁原文，逐字粘贴）','场景固定（场景锁原文，逐字粘贴）','画面质感（画风锁原文/版本）',
  '首帧提示词（英文）','中文版首帧提示词','运动提示词（Camera + Subject）','专项负面词',
  '环境音/音效','配乐情绪','模型/档位/种子','状态','备注'
)

$firstLine = ''
$reader = New-Object System.IO.StreamReader($full, [System.Text.Encoding]::UTF8, $true)
try { $firstLine = $reader.ReadLine() } finally { $reader.Close() }
if ($null -eq $firstLine) { Write-Output '[错误] 文件为空'; exit 2 }
$firstLine = $firstLine.TrimStart([char]0xFEFF)
$headers = @($firstLine -split ',' | ForEach-Object { $_.Trim().Trim('"') })

$missing = @()
foreach ($c in $required) { if ($headers -notcontains $c) { $missing += $c } }
if ($missing.Count -gt 0) {
  Write-Output ('[错误] 表头缺少列：' + ($missing -join '、'))
  Write-Output ('[提示] 请直接使用 video-storyboard/assets/分镜表模板.csv，不要改表头文字或删列。')
  exit 2
}
$extra = @()
foreach ($h in $headers) { if ($required -notcontains $h -and $h -ne '') { $extra += $h } }

$rows = @(Import-Csv -LiteralPath $full -Encoding UTF8)
if ($rows.Count -eq 0) { Write-Output '[提示] 只有表头，没有数据行。'; exit 0 }

$errors = New-Object System.Collections.Generic.List[string]
$warns  = New-Object System.Collections.Generic.List[string]
$exampleCount = 0
$pendingCount = 0
$emptyShotCount = 0
$lensCounts = @{}
$totalNumeric = 0
$prevEnd = $null
$prevLabel = ''
$rowNo = 0

function Add-Err([string]$m) { $script:errors.Add($m) }
function Add-Warn([string]$m) { $script:warns.Add($m) }
function Getv($r, [string]$c) {
  $v = $r.$c
  if ($null -eq $v) { return '' }
  return ([string]$v).Trim()
}
function To-Sec([string]$mm, [string]$ss) {
  return ([int]$mm * 60 + [int]$ss)
}
function SecToStr([int]$sec) {
  $mm = [int][Math]::Floor($sec / 60)
  $ss = $sec % 60
  return ('{0:00}:{1:00}' -f $mm, $ss)
}

foreach ($row in $rows) {
  $rowNo++
  $id = Getv $row '镜号'
  $remark = Getv $row '备注'
  if ($id -like '示例*' -or $remark -match '示例行') { $exampleCount++; continue }

  $tag = "第 $rowNo 行（镜 $id）"
  if ($id -eq '') { Add-Err "$tag：镜号为空" }
  if ($tag -match '（镜 ）') { $tag = "第 $rowNo 行" }

  # --- 时间码 / 时长 ---
  $tc = Getv $row '起止时间码'
  $durRaw = Getv $row '时长(s)'
  $tcNorm = $tc -replace '–', '-' -replace '—', '-'
  if ($tc -match '^待配音后确定' -or $tc -eq '') {
    $pendingCount++
  } else {
    $m = [regex]::Match($tcNorm, '^(\d{1,2}):(\d{2})\s*[-~至]\s*(\d{1,2}):(\d{2})$')
    if (-not $m.Success) {
      Add-Err "$tag：起止时间码格式不对（要 00:00-00:09，或整列写 待配音后确定）：「$tc」"
    } else {
      $s = To-Sec $m.Groups[1].Value $m.Groups[2].Value
      $e = To-Sec $m.Groups[3].Value $m.Groups[4].Value
      if ($e -le $s) { Add-Err "$tag：时间码止 ≤ 起：「$tc」" }
      if ($null -ne $prevEnd -and $s -ne $prevEnd) {
        Add-Err ("$tag：与上一镜（$prevLabel）时间码不连续：上一镜止 " + (SecToStr $prevEnd) + "，本镜起 " + (SecToStr $s))
      }
      $prevEnd = $e
      $prevLabel = "镜 $id"
      $md = [regex]::Match($durRaw, '^(\d+(?:\.\d+)?)\s*s?$')
      if ($md.Success) {
        $d = [double]::Parse($md.Groups[1].Value, [System.Globalization.CultureInfo]::InvariantCulture)
        if ([Math]::Abs($d - ($e - $s)) -gt 1.5) {
          Add-Err ("$tag：时长(s)=$durRaw 与时间码差 " + ($e - $s) + "s 不一致（允许 ±1.5s）")
        }
      } else {
        Add-Err "$tag：时长(s)要写数字+s（如 5s / 14s），实际：「$durRaw」"
      }
    }
  }

  # --- 旁白 ---
  $narr = Getv $row '对应旁白（全文）'
  if ($narr -eq '') { Add-Err "$tag：对应旁白（全文）为空（必须贴脚本原文，不许缩写）" }
  elseif ($narr -match '…|\.\.\.' -or $narr -match '（缩写）|（略）') { Add-Warn "$tag：旁白疑似缩写（含 … 或「略」），请贴全文" }

  # --- 景别 / 机位 ---
  $shot = Getv $row '景别'
  $shotOk = $false
  $group = ''
  if ($shot -match '^(大远景|远景)') { $shotOk = $true; $group = 'wide' }
  elseif ($shot -match '^全景') { $shotOk = $true; $group = 'wide' }
  elseif ($shot -match '^中景') { $shotOk = $true; $group = 'medium' }
  elseif ($shot -match '^中近景') { $shotOk = $true; $group = 'medium' }
  elseif ($shot -match '^近景') { $shotOk = $true; $group = 'near' }
  elseif ($shot -match '^(特写|大特写)') { $shotOk = $true; $group = 'close' }
  if (-not $shotOk) { Add-Err "$tag：景别必须是大远景/远景/全景/中景/中近景/近景/特写/大特写之一，实际：「$shot」" }

  $cam = Getv $row '机位（高度/角度）'
  if ($cam -eq '') { Add-Err "$tag：机位（高度/角度）为空" }
  elseif ($cam.Length -lt 6) { Add-Err "$tag：机位写得太短，要写高度+角度+构图位置：「$cam」" }
  elseif ($cam -notmatch '平视|低机位|高机位|俯拍|仰拍|顶拍|眼平|视线|齐平|略低|略高|机位|角度') { Add-Warn "$tag：机位建议含高度/角度词（平视/低机位/高机位/俯拍/仰拍…）" }

  # --- 焦段 / 光圈 / 景深 ---
  $lensRaw = Getv $row '焦段(mm)'
  $apertureRaw = Getv $row '光圈'
  $lensNum = $null
  $is2D = $false
  if ($lensRaw -match '^不适用') {
    $is2D = $true
  } else {
    $ml = [regex]::Match($lensRaw, '^(\d{2,3})\s*mm$')
    if (-not $ml.Success) {
      Add-Err "$tag：焦段(mm)必须写具体毫米数（如 35mm / 24mm / 50mm / 85mm），不能写「广角/中长焦/标准」：「$lensRaw」"
    } else {
      $lensNum = [int]$ml.Groups[1].Value
      if ($lensNum -lt 14 -or $lensNum -gt 200) { Add-Warn "$tag：焦段 $lensRaw 超出常见范围 14–200mm，请确认" }
      $totalNumeric++
      $key = "$lensNum" + 'mm'
      if ($lensCounts.ContainsKey($key)) { $lensCounts[$key]++ } else { $lensCounts[$key] = 1 }
    }
  }

  $ap = $null
  if (-not $is2D) {
    $ma = [regex]::Match($apertureRaw, '^f/(\d+(?:\.\d+)?)$')
    if (-not $ma.Success) {
      Add-Err "$tag：光圈必须写 f/数字（如 f/2.8、f/4、f/8），实际：「$apertureRaw」"
    } else {
      $ap = [double]::Parse($ma.Groups[1].Value, [System.Globalization.CultureInfo]::InvariantCulture)
      if ($ap -ge 1.19 -and $ap -le 1.41) { Add-Err "$tag：禁用 f/1.2–f/1.4 人像奶油虚化（实际 f/$ap）" }
      if ($shotOk -and $group -eq 'wide' -and ($ap -lt 5.59 -or $ap -gt 8.01)) {
        Add-Err "$tag：景别「$shot」应配 f/5.6–f/8（大景深），实际 f/$ap"
      }
      if ($shotOk -and $group -eq 'medium' -and ($ap -lt 2.79 -or $ap -gt 4.01)) {
        Add-Err "$tag：景别「$shot」应配 f/2.8–f/4（中等景深），实际 f/$ap"
      }
      if ($shotOk -and $group -eq 'near' -and ($ap -lt 2.79 -or $ap -gt 4.01)) {
        Add-Err "$tag：景别「$shot」应配 f/2.8–f/4（中等偏浅景深），实际 f/$ap"
      }
      if ($shotOk -and $group -eq 'close' -and ($ap -lt 1.99 -or $ap -gt 2.81)) {
        Add-Err "$tag：景别「$shot」应配 f/2–f/2.8（浅景深），实际 f/$ap"
      }
    }
  }

  $dof = Getv $row '景深（焦点与虚化）'
  if ($dof -eq '') { Add-Err "$tag：景深（焦点与虚化）为空（2D 画风写「不适用（2D 画风）」）" }
  elseif ($is2D) {
    if ($dof -notmatch '不适用') { Add-Err "$tag：2D 画风的景深列请统一写「不适用（2D 画风）」：「$dof」" }
  }
  else {
    if ($dof -notmatch '(大|深|中等|中|浅|小)景深') { Add-Err "$tag：景深要写清程度（大景深/中等景深/浅景深）：「$dof」" }
    if ($dof -notmatch '焦点') { Add-Err "$tag：景深必须写清「焦点」在哪：「$dof」" }
    if ($dof -match '^(浅景深|大光圈虚化|背景虚化|景深)$') { Add-Err "$tag：景深写得太笼统，要写「程度 + 焦点 + 前景/背景虚化范围」：「$dof」" }
    if ($dof.Length -lt 12) { Add-Err "$tag：景深写得太短（<12 字）：「$dof」" }
  }

  # --- 运镜 ---
  $move = Getv $row '运镜（一镜一动）'
  if ($move -eq '') { Add-Err "$tag：运镜（一镜一动）为空" }
  else {
    if ($move -match '环绕|甩镜|快速变焦|快速推|快速拉|旋转|whip|orbit|fast zoom') { Add-Err "$tag：运镜禁用环绕/甩镜/快速变焦/快速推拉：「$move」" }
    if ($move -notmatch '固定|静止|稳|推|拉|升|降|横移|摇|跟|移') { Add-Err "$tag：运镜要写一个具体动作（固定/缓推/慢拉/慢升/慢降/慢横移）：「$move」" }
    if ($move -notmatch '慢|缓|徐|匀速|固定|静止|稳') { Add-Warn "$tag：运镜建议写明速度（很慢/缓慢/匀速/固定）：「$move」" }
  }

  # --- 三层 ---
  foreach ($c in @('前景','主体','背景')) {
    $v = Getv $row $c
    if ($v -eq '') { Add-Err "$tag：$c 为空" }
    elseif ($v.Length -lt 4) { Add-Err "$tag：$c 写得太短：「$v」" }
  }

  # --- 光线 / 时辰 / 空气 ---
  $light = Getv $row '光线（光源/方向/软硬/阴影）'
  if ($light -eq '') { Add-Err "$tag：光线（光源/方向/软硬/阴影）为空" }
  else {
    if ($light -match '^(自然光|光线自然|氛围光|电影光|光线柔和|光线好看)$') { Add-Err "$tag：光线不能写空话（自然光/氛围光/电影光），要写光源+方向+软硬+阴影：「$light」" }
    if ($light.Length -lt 10) { Add-Err "$tag：光线写得太短（<10 字）：「$light」" }
    if ($light -notmatch '光|灯|烛|火|月|窗|雪|天') { Add-Err "$tag：光线要写清光源（窗光/烛光/雪光/顶灯/油灯…）：「$light」" }
    if ($light -notmatch '左|右|上|下|前|后|侧|顶|逆|顺|窗|烛|灯|雪|天|阳光|月光|漫射|斜') { Add-Err "$tag：光线要写清方向（左/右/上方/侧逆/顶光…）：「$light」" }
    if ($light -notmatch '软|硬|漫射|直射|柔') { Add-Err "$tag：光线要写清软硬（软光/硬光/漫射/直射）：「$light」" }
    if ($light -notmatch '阴影|暗部|投影|影') { Add-Err "$tag：光线要写清阴影/暗部（落哪、软硬、是否补光）：「$light」" }
    if ($light -match '氛围感|高级感|电影感') { Add-Warn "$tag：光线里的「氛围感/高级感/电影感」是空词，删掉或换成具体描述" }
  }

  $tod = Getv $row '时辰与天气'
  if ($tod -eq '') { Add-Err "$tag：时辰与天气为空" }
  elseif ($tod.Length -lt 4) { Add-Err "$tag：时辰与天气写得太短：「$tod」" }

  $air = Getv $row '空气与生活痕迹'
  if ($air -eq '') { Add-Err "$tag：空气与生活痕迹为空（至少写 1 项：雪/雨/雾/烟/哈气/尘/风/脚印/磨损…）" }
  elseif ($air -match '^(无|—|-|无空气痕迹|无特别空气痕迹)$') { Add-Err "$tag：空气与生活痕迹不能只写「$air」；至少要 1 项物理细节，棚拍写「无（棚拍净景）」并备注原因" }
  elseif ($air -match '^无（') { Add-Warn "$tag：空气痕迹写「$air」，确认备注里说明了棚拍/实拍原因" }

  # --- 表演 ---
  $act = Getv $row '主体表演（动作/姿态/表情/朝向/速度）'
  if ($act -eq '') { Add-Err "$tag：主体表演（动作/姿态/表情/朝向/速度）为空" }
  elseif ($act.Length -lt 6) { Add-Err "$tag：主体表演写得太短（<6 字）：「$act」" }

  # --- 人物固定 / 场景固定 / 画面质感 ---
  $person = Getv $row '人物固定（角色锁原文，逐字粘贴）'
  if ($person -eq '') { Add-Err "$tag：人物固定（角色锁原文）为空；空镜写「无人物（空镜）」，有人物必须逐字粘贴角色锁原文" }
  else {
    if ($person -match '同上|同前|见上|见前|^略$|^—$|^-$') { Add-Err "$tag：人物固定不能写「同上/同前/略」，必须逐字粘贴角色锁原文" }
    if ($person -match '角色锁原文|贴角色锁|待补|待定|TBD|placeholder') { Add-Err "$tag：人物固定还是占位文字，请粘贴角色锁原文：「$person」" }
    if ($person -match '^无人物') { $emptyShotCount++ }
    elseif ($person.Length -lt 20) { Add-Err "$tag：人物固定太短（<20 字），不像完整的角色锁原文；空镜请写「无人物（空镜）」" }
  }

  $scene = Getv $row '场景固定（场景锁原文，逐字粘贴）'
  if ($scene -eq '') { Add-Err "$tag：场景固定（场景锁原文）为空" }
  else {
    if ($scene -match '同上|同前|见上|见前|^略$|^—$|^-$') { Add-Err "$tag：场景固定不能写「同上/同前/略」，必须逐字粘贴场景锁原文" }
    if ($scene -match '场景锁原文|贴场景锁|待补|待定|TBD|placeholder') { Add-Err "$tag：场景固定还是占位文字，请粘贴场景锁原文：「$scene」" }
    if ($scene.Length -lt 15) { Add-Err "$tag：场景固定太短（<15 字），不像完整的场景锁原文" }
  }

  $look = Getv $row '画面质感（画风锁原文/版本）'
  if ($look -eq '') { Add-Err "$tag：画面质感（画风锁原文/版本）为空" }
  else {
    if ($look -match '同上|同前|见上|见前|^略$|^—$|^-$') { Add-Err "$tag：画面质感不能写「同上/略」，必须写画风锁原文或版本+关键质感词" }
    if ($look -match '画风锁原文|待补|待定|TBD|placeholder') { Add-Err "$tag：画面质感还是占位文字，请写画风锁原文/版本：「$look」" }
    if ($look.Length -lt 12) { Add-Err "$tag：画面质感写得太短（<12 字）：「$look」" }
    if ($look -notmatch '颗粒|胶片|光晕|halation|暗角|质感|画风锁|24fps|24帧|180') { Add-Warn "$tag：画面质感缺具体质感词（颗粒/胶片/光晕/halation/暗角/24fps/180°快门…）" }
  }

  # --- 提示词三列 ---
  $p1 = Getv $row '首帧提示词（英文）'
  $isLivePhoto = ($p1 -match '定版照片|实拍|不生成|不适用')
  if ($p1 -eq '') { Add-Err "$tag：首帧提示词（英文）为空（第 1 镜定版照片写「定版照片（不生成）」）" }
  elseif (-not $isLivePhoto) {
    if ($p1.Length -lt 40) { Add-Err "$tag：首帧提示词太短（<40 字符），不像完整提示词" }
    if (-not $is2D) {
      if ($lensNum -ne $null -and $p1 -notmatch ("(?<!\d)" + $lensNum + "\s*mm")) { Add-Err "$tag：首帧提示词里没写本行焦段 $lensRaw（提示词要与分镜表一致）" }
      if ($ap -ne $null -and $p1 -notmatch ("f/" + [regex]::Escape($apertureRaw.Substring(2)) + "(?!\d)")) { Add-Err "$tag：首帧提示词里没写本行光圈 $apertureRaw（提示词要与分镜表一致）" }
    }
    if ($p1 -notmatch 'deep focus|depth of field|out of focus|in focus|sharp focus|shallow focus|focus on') { Add-Warn "$tag：首帧提示词建议写清景深/焦点（deep focus / moderate depth of field / focus on…）" }
    if ($p1 -match 'epic|breathtaking|stunning|masterpiece|best quality|8k|ultra detailed|cinematic lighting|atmosphere') { Add-Warn "$tag：首帧提示词里疑似空泛/营销词（epic/stunning/8k/cinematic lighting…），建议换成具体名词与参数" }
  }

  $p2 = Getv $row '中文版首帧提示词'
  if ($p2 -eq '') { Add-Err "$tag：中文版首帧提示词为空（国内模型用；确实不用写「—」但建议填）" }
  elseif ($p2 -match '^—$|^-$') { Add-Warn "$tag：中文版首帧提示词写「—」，国内模型将没有中文提示词可用" }
  elseif ($isLivePhoto -or $is2D) { }
  else {
    if ($p2.Length -lt 15) { Add-Err "$tag：中文版首帧提示词太短（<15 字）" }
    if ($lensNum -ne $null -and $p2 -notmatch ($lensNum.ToString() + '\s*mm')) { Add-Err "$tag：中文版首帧提示词里没写本行焦段 $lensRaw" }
    if ($ap -ne $null -and $p2 -notmatch ('f/' + [regex]::Escape($apertureRaw.Substring(2)) + '(?!\d)')) { Add-Err "$tag：中文版首帧提示词里没写本行光圈 $apertureRaw" }
  }

  $mv = Getv $row '运动提示词（Camera + Subject）'
  if ($mv -eq '') { Add-Err "$tag：运动提示词（Camera + Subject）为空" }
  else {
    if ($mv.Length -lt 15) { Add-Err "$tag：运动提示词太短（<15 字符）" }
    if ($mv -notmatch 'Camera|镜头|运镜|运镜提示词|镜头运动') { Add-Err "$tag：运动提示词要写清 Camera（镜头运动）+ Subject（主体动作）：「$mv」" }
    if ($mv -match '快速变焦|环绕|甩镜|whip|orbit|fast zoom') { Add-Err "$tag：运动提示词禁用快速变焦/环绕/甩镜" }
    if ($mv -notmatch 'slow|very slow|steady|slowly|慢|缓|稳') { Add-Warn "$tag：运动提示词建议写明速度（slow/very slow/steady/缓慢）" }
  }

  $neg = Getv $row '专项负面词'
  if ($neg -eq '') { Add-Err "$tag：专项负面词为空（至少写本镜专项负面词，如 text, plaque, extra fingers）" }
  elseif ($neg.Length -lt 3) { Add-Err "$tag：专项负面词太短：「$neg」" }

  # --- 声音 / 状态 ---
  $sfx = Getv $row '环境音/音效'
  if ($sfx -eq '') { Add-Err "$tag：环境音/音效为空" }
  $mus = Getv $row '配乐情绪'
  if ($mus -eq '') { Add-Err "$tag：配乐情绪为空" }
  $st = Getv $row '状态'
  $states = @('待生成','首帧已选','片段已选','已调色','已验收','已发布')
  if ($st -eq '') { Add-Err "$tag：状态为空（应为：待生成/首帧已选/片段已选/已调色/已验收/已发布）" }
  elseif ($states -notcontains $st) { Add-Err "$tag：状态「$st」不在枚举里（待生成/首帧已选/片段已选/已调色/已验收/已发布）" }
}

# --- 汇总 ---
Write-Output '=========================================='
Write-Output ('分镜表校验：' + $full)
Write-Output ('列数：' + $headers.Count + '（标准 ' + $required.Count + ' 列）' + $(if ($extra.Count -gt 0) { '；多出列：' + ($extra -join '、') } else { '' }))
$dataRows = $rowNo - $exampleCount
Write-Output ("数据行：$dataRows 条（示例行 $exampleCount 条已跳过；待配音 $pendingCount 条；空镜 $emptyShotCount 条）")
if ($totalNumeric -gt 0) {
  $parts = @()
  foreach ($k in ($lensCounts.Keys | Sort-Object { [int]($_ -replace 'mm','') })) {
    $parts += ("{0}×{1}（{2}%）" -f $k, $lensCounts[$k], [Math]::Round(100.0 * $lensCounts[$k] / $totalNumeric, 0))
  }
  Write-Output ('焦段分布：' + ($parts -join ' / ') + "（共 $totalNumeric 个数值焦段）")
  $p35 = 0
  if ($lensCounts.ContainsKey('35mm')) { $p35 = $lensCounts['35mm'] }
  $r35 = 100.0 * $p35 / $totalNumeric
  if ($r35 -lt 45 -or $r35 -gt 65) {
    Add-Warn ("35mm 占比 " + [Math]::Round($r35, 0) + '%（目标 50–60%，允许 45–65%）')
  }
  $wideN = 0
  foreach ($k in @('24mm','28mm')) { if ($lensCounts.ContainsKey($k)) { $wideN += $lensCounts[$k] } }
  if ($totalNumeric -gt 0 -and (100.0 * $wideN / $totalNumeric) -gt 25) {
    Add-Warn ("24–28mm 占比 " + [Math]::Round(100.0 * $wideN / $totalNumeric, 0) + '%（建议约 15%，不超过 25%）')
  }
  $teleN = 0
  foreach ($k in $lensCounts.Keys) { if ([int]($k -replace 'mm','') -ge 85) { $teleN += $lensCounts[$k] } }
  if ($totalNumeric -gt 0 -and (100.0 * $teleN / $totalNumeric) -gt 20) {
    Add-Warn ("85mm 以上占比 " + [Math]::Round(100.0 * $teleN / $totalNumeric, 0) + '%（建议约 10%，不超过 20%）')
  }
}
if ($pendingCount -gt 0 -and $pendingCount -lt $dataRows) {
  Add-Warn ("有 $pendingCount 条时间码为「待配音后确定」、其余已填；同一张表建议统一：要么全待定，要么全按音频时间轴填")
}

Write-Output '------------------------------------------'
if ($errors.Count -eq 0) {
  Write-Output '[错误] 0 条'
} else {
  Write-Output ('[错误] ' + $errors.Count + ' 条：')
  $i = 0
  foreach ($e in $errors) { $i++; Write-Output ("  E{0:00} {1}" -f $i, $e) }
}
if ($warns.Count -eq 0) {
  Write-Output '[提醒] 0 条'
} else {
  Write-Output ('[提醒] ' + $warns.Count + ' 条：')
  $j = 0
  foreach ($w in $warns) { $j++; Write-Output ("  W{0:00} {1}" -f $j, $w) }
}
Write-Output '------------------------------------------'
if ($dataRows -eq 0) {
  Write-Output '结果：只有示例行 / 没有实际镜头（模板自检通过；请把示例行替换成真实镜头后再跑）'
  exit 0
}
if ($errors.Count -eq 0) {
  Write-Output ("结果：通过（0 错误，$($warns.Count) 提醒）")
  exit 0
} else {
  Write-Output ("结果：未通过（$($errors.Count) 错误，$($warns.Count) 提醒）——改完再交")
  exit 1
}
