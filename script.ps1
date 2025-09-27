# cd "D:\Code\prevent_exe_internet_connection"
# Adobe
# "C:\Program Files\Adobe\Acrobat DC\Acrobat\Acrobat.exe"
# .\script.ps1 -ExePath "C:\Program Files\Adobe\Acrobat DC\Acrobat\Acrobat.exe" -RuleName "Acrobat"
# .\script.ps1 -ExePath "C:\Program Files\Adobe\Acrobat DC\Acrobat\AcroCEF\AcroCEF.exe" -RuleName "Acrobat_2"
# .\script.ps1 -ExePath "C:\Program Files\Adobe\Acrobat DC\Acrobat\acrocef_1\AcroCEF.exe" -RuleName "Acrobat_3"
# .\script.ps1 -ExePath "C:\Program Files\Adobe\Acrobat DC\Acrobat\x86\Acrobat\Acrobat.exe" -RuleName "Acrobat_4"

# Snagit
# .\script.ps1 -ExePath "C:\Program Files\TechSmith\Snagit 2025\SnagitCapture.exe" -RuleName "SnagitCapture"
# .\script.ps1 -ExePath "C:\Program Files\TechSmith\Snagit 2025\SnagitEditor.exe" -RuleName "SnagitEditor"
# .\script.ps1 -ExePath "C:\Program Files\TechSmith\Snagit 2025\SnagPriv.exe" -RuleName "SnagPriv"
# "C:\Program Files\TechSmith\Snagit 2025\SnagitCapture.exe"
# "C:\Program Files\TechSmith\Snagit 2025\SnagitEditor.exe"
# "C:\Program Files\TechSmith\Snagit 2025\SnagPriv.exe"
    

# Windows 11 阻止exe程序联网脚本
# 需要以管理员权限运行此脚本

param(
    [Parameter(Mandatory=$false)]
    [string]$ExePath,
    
    [Parameter(Mandatory=$false)]
    [string]$Action = "Block",
    
    [Parameter(Mandatory=$false)]
    [switch]$List,
    
    [Parameter(Mandatory=$false)]
    [switch]$Remove,
    
    [Parameter(Mandatory=$false)]
    [string]$RuleName
)

# 检查是否以管理员权限运行
function Test-Administrator {
    $currentUser = [Security.Principal.WindowsIdentity]::GetCurrent()
    $principal = New-Object Security.Principal.WindowsPrincipal($currentUser)
    return $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

# 创建防火墙规则阻止exe联网
function Block-ExeInternet {
    param(
        [string]$ExePath,
        [string]$RuleName
    )
    
    if (-not (Test-Path $ExePath)) {
        Write-Error "指定的exe文件路径不存在: $ExePath"
        return
    }
    
    try {
        # 创建出站规则（阻止程序向外连接）
        $outboundRule = "Block_$RuleName" + "_Outbound"
        New-NetFirewallRule -DisplayName $outboundRule -Direction Outbound -Program $ExePath -Action Block -Enabled True
        Write-Host "✓ 已创建出站阻止规则: $outboundRule" -ForegroundColor Green
        
        # 创建入站规则（阻止程序接收连接）
        $inboundRule = "Block_$RuleName" + "_Inbound"
        New-NetFirewallRule -DisplayName $inboundRule -Direction Inbound -Program $ExePath -Action Block -Enabled True
        Write-Host "✓ 已创建入站阻止规则: $inboundRule" -ForegroundColor Green
        
        Write-Host "🔒 已成功阻止 $ExePath 的网络连接" -ForegroundColor Yellow
    }
    catch {
        Write-Error "创建防火墙规则时出错: $($_.Exception.Message)"
    }
}

# 允许exe联网（移除阻止规则）
function Allow-ExeInternet {
    param(
        [string]$RuleName
    )
    
    try {
        $outboundRule = "Block_$RuleName" + "_Outbound"
        $inboundRule = "Block_$RuleName" + "_Inbound"
        
        # 移除出站规则
        $outRule = Get-NetFirewallRule -DisplayName $outboundRule -ErrorAction SilentlyContinue
        if ($outRule) {
            Remove-NetFirewallRule -DisplayName $outboundRule
            Write-Host "✓ 已移除出站阻止规则: $outboundRule" -ForegroundColor Green
        }
        
        # 移除入站规则
        $inRule = Get-NetFirewallRule -DisplayName $inboundRule -ErrorAction SilentlyContinue
        if ($inRule) {
            Remove-NetFirewallRule -DisplayName $inboundRule
            Write-Host "✓ 已移除入站阻止规则: $inboundRule" -ForegroundColor Green
        }
        
        if ($outRule -or $inRule) {
            Write-Host "🔓 已允许 $RuleName 的网络连接" -ForegroundColor Yellow
        } else {
            Write-Warning "未找到名为 $RuleName 的阻止规则"
        }
    }
    catch {
        Write-Error "移除防火墙规则时出错: $($_.Exception.Message)"
    }
}

# 列出所有由此脚本创建的防火墙规则
function List-BlockedPrograms {
    try {
        $rules = Get-NetFirewallRule | Where-Object { $_.DisplayName -like "Block_*" }
        
        if ($rules.Count -eq 0) {
            Write-Host "未找到任何阻止程序的防火墙规则" -ForegroundColor Yellow
            return
        }
        
        Write-Host "`n当前被阻止联网的程序：" -ForegroundColor Cyan
        Write-Host "=" * 50 -ForegroundColor Cyan
        
        $groupedRules = $rules | Group-Object { ($_.DisplayName -split "_")[1] }
        
        foreach ($group in $groupedRules) {
            $programName = $group.Name
            $ruleCount = $group.Count
            
            # 获取程序路径
            $sampleRule = $group.Group[0]
            $programPath = (Get-NetFirewallApplicationFilter -AssociatedNetFirewallRule $sampleRule).Program
            
            Write-Host "程序名称: $programName" -ForegroundColor White
            Write-Host "程序路径: $programPath" -ForegroundColor Gray
            Write-Host "规则数量: $ruleCount (入站 + 出站)" -ForegroundColor Gray
            Write-Host "-" * 30
        }
    }
    catch {
        Write-Error "列出防火墙规则时出错: $($_.Exception.Message)"
    }
}

# 显示使用帮助
function Show-Help {
    Write-Host @"
Windows 11 阻止exe程序联网脚本使用说明
========================================

参数说明：
-ExePath    : exe文件的完整路径
-RuleName   : 防火墙规则名称（用于标识）
-Action     : 操作类型 (Block/Allow, 默认为Block)
-List       : 列出所有被阻止的程序
-Remove     : 移除指定程序的阻止规则

使用示例：
1. 阻止程序联网：
   .\script.ps1 -ExePath "C:\Program Files\SomeApp\app.exe" -RuleName "SomeApp"

2. 允许程序联网（移除阻止）：
   .\script.ps1 -RuleName "SomeApp" -Action Allow

3. 列出所有被阻止的程序：
   .\script.ps1 -List

4. 移除特定程序的阻止规则：
   .\script.ps1 -Remove -RuleName "SomeApp"

注意事项：
- 必须以管理员权限运行此脚本
- 程序路径必须是完整的绝对路径
- 规则名称用于标识和管理防火墙规则
"@ -ForegroundColor White
}

# 主函数
function Main {
    Write-Host "Windows 11 程序网络连接管理工具" -ForegroundColor Cyan
    Write-Host "=================================" -ForegroundColor Cyan
    
    # 检查管理员权限
    if (-not (Test-Administrator)) {
        Write-Error "此脚本需要管理员权限才能运行！请右键选择'以管理员身份运行'"
        exit 1
    }
    
    # 处理不同的操作
    if ($List) {
        List-BlockedPrograms
        return
    }
    
    if ($Remove -and $RuleName) {
        Allow-ExeInternet -RuleName $RuleName
        return
    }
    
    if ($ExePath -and $RuleName) {
        if ($Action -eq "Block") {
            Block-ExeInternet -ExePath $ExePath -RuleName $RuleName
        } elseif ($Action -eq "Allow") {
            Allow-ExeInternet -RuleName $RuleName
        } else {
            Write-Error "无效的操作类型: $Action. 请使用 'Block' 或 'Allow'"
        }
        return
    }
    
    # 如果没有提供参数，显示帮助
    Show-Help
}

# 运行主函数
Main