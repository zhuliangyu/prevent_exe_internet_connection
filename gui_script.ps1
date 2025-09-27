# Windows 11 程序联网管理 - 图形化界面版本
# 需要以管理员权限运行

Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

# 检查管理员权限
function Test-Administrator {
    $currentUser = [Security.Principal.WindowsIdentity]::GetCurrent()
    $principal = New-Object Security.Principal.WindowsPrincipal($currentUser)
    return $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

if (-not (Test-Administrator)) {
    [System.Windows.Forms.MessageBox]::Show("此脚本需要管理员权限才能运行！`n请右键选择'以管理员身份运行'", "权限不足", [System.Windows.Forms.MessageBoxButtons]::OK, [System.Windows.Forms.MessageBoxIcon]::Error)
    exit 1
}

# 创建主窗口
$form = New-Object System.Windows.Forms.Form
$form.Text = "Windows 11 程序联网管理工具"
$form.Size = New-Object System.Drawing.Size(600, 500)
$form.StartPosition = "CenterScreen"
$form.FormBorderStyle = "FixedDialog"
$form.MaximizeBox = $false

# 标题标签
$titleLabel = New-Object System.Windows.Forms.Label
$titleLabel.Location = New-Object System.Drawing.Point(20, 20)
$titleLabel.Size = New-Object System.Drawing.Size(560, 30)
$titleLabel.Text = "Windows 11 程序网络连接管理工具"
$titleLabel.Font = New-Object System.Drawing.Font("Microsoft YaHei", 14, [System.Drawing.FontStyle]::Bold)
$titleLabel.ForeColor = "DarkBlue"
$form.Controls.Add($titleLabel)

# 分组框 - 阻止程序联网
$blockGroup = New-Object System.Windows.Forms.GroupBox
$blockGroup.Location = New-Object System.Drawing.Point(20, 60)
$blockGroup.Size = New-Object System.Drawing.Size(550, 150)
$blockGroup.Text = "阻止程序联网"
$form.Controls.Add($blockGroup)

# 程序路径标签
$pathLabel = New-Object System.Windows.Forms.Label
$pathLabel.Location = New-Object System.Drawing.Point(20, 30)
$pathLabel.Size = New-Object System.Drawing.Size(80, 25)
$pathLabel.Text = "程序路径："
$blockGroup.Controls.Add($pathLabel)

# 程序路径文本框
$pathTextBox = New-Object System.Windows.Forms.TextBox
$pathTextBox.Location = New-Object System.Drawing.Point(100, 30)
$pathTextBox.Size = New-Object System.Drawing.Size(350, 25)
$blockGroup.Controls.Add($pathTextBox)

# 浏览按钮
$browseButton = New-Object System.Windows.Forms.Button
$browseButton.Location = New-Object System.Drawing.Point(460, 30)
$browseButton.Size = New-Object System.Drawing.Size(70, 25)
$browseButton.Text = "浏览..."
$browseButton.Add_Click({
    $openFileDialog = New-Object System.Windows.Forms.OpenFileDialog
    $openFileDialog.Filter = "可执行文件 (*.exe)|*.exe"
    $openFileDialog.Title = "选择要阻止联网的程序"
    
    if ($openFileDialog.ShowDialog() -eq [System.Windows.Forms.DialogResult]::OK) {
        $pathTextBox.Text = $openFileDialog.FileName
        # 自动生成规则名称
        $fileName = [System.IO.Path]::GetFileNameWithoutExtension($openFileDialog.FileName)
        $ruleNameTextBox.Text = $fileName
    }
})
$blockGroup.Controls.Add($browseButton)

# 规则名称标签
$ruleLabel = New-Object System.Windows.Forms.Label
$ruleLabel.Location = New-Object System.Drawing.Point(20, 70)
$ruleLabel.Size = New-Object System.Drawing.Size(80, 25)
$ruleLabel.Text = "规则名称："
$blockGroup.Controls.Add($ruleLabel)

# 规则名称文本框
$ruleNameTextBox = New-Object System.Windows.Forms.TextBox
$ruleNameTextBox.Location = New-Object System.Drawing.Point(100, 70)
$ruleNameTextBox.Size = New-Object System.Drawing.Size(200, 25)
$blockGroup.Controls.Add($ruleNameTextBox)

# 阻止按钮
$blockButton = New-Object System.Windows.Forms.Button
$blockButton.Location = New-Object System.Drawing.Point(320, 70)
$blockButton.Size = New-Object System.Drawing.Size(80, 30)
$blockButton.Text = "阻止联网"
$blockButton.BackColor = "LightCoral"
$blockButton.Add_Click({
    if ([string]::IsNullOrWhiteSpace($pathTextBox.Text) -or [string]::IsNullOrWhiteSpace($ruleNameTextBox.Text)) {
        [System.Windows.Forms.MessageBox]::Show("请填写程序路径和规则名称！", "输入错误", [System.Windows.Forms.MessageBoxButtons]::OK, [System.Windows.Forms.MessageBoxIcon]::Warning)
        return
    }
    
    try {
        $exePath = $pathTextBox.Text
        $ruleName = $ruleNameTextBox.Text
        
        # 创建防火墙规则
        $outboundRule = "Block_$ruleName" + "_Outbound"
        $inboundRule = "Block_$ruleName" + "_Inbound"
        
        New-NetFirewallRule -DisplayName $outboundRule -Direction Outbound -Program $exePath -Action Block -Enabled True
        New-NetFirewallRule -DisplayName $inboundRule -Direction Inbound -Program $exePath -Action Block -Enabled True
        
        [System.Windows.Forms.MessageBox]::Show("已成功阻止 $ruleName 的网络连接！", "操作成功", [System.Windows.Forms.MessageBoxButtons]::OK, [System.Windows.Forms.MessageBoxIcon]::Information)
        
        # 刷新列表
        Update-BlockedList
        
        # 清空输入框
        $pathTextBox.Text = ""
        $ruleNameTextBox.Text = ""
    }
    catch {
        [System.Windows.Forms.MessageBox]::Show("操作失败：$($_.Exception.Message)", "错误", [System.Windows.Forms.MessageBoxButtons]::OK, [System.Windows.Forms.MessageBoxIcon]::Error)
    }
})
$blockGroup.Controls.Add($blockButton)

# 允许按钮
$allowButton = New-Object System.Windows.Forms.Button
$allowButton.Location = New-Object System.Drawing.Point(410, 70)
$allowButton.Size = New-Object System.Drawing.Size(80, 30)
$allowButton.Text = "允许联网"
$allowButton.BackColor = "LightGreen"
$allowButton.Add_Click({
    if ([string]::IsNullOrWhiteSpace($ruleNameTextBox.Text)) {
        [System.Windows.Forms.MessageBox]::Show("请填写规则名称！", "输入错误", [System.Windows.Forms.MessageBoxButtons]::OK, [System.Windows.Forms.MessageBoxIcon]::Warning)
        return
    }
    
    try {
        $ruleName = $ruleNameTextBox.Text
        $outboundRule = "Block_$ruleName" + "_Outbound"
        $inboundRule = "Block_$ruleName" + "_Inbound"
        
        # 移除防火墙规则
        $outRule = Get-NetFirewallRule -DisplayName $outboundRule -ErrorAction SilentlyContinue
        if ($outRule) { Remove-NetFirewallRule -DisplayName $outboundRule }
        
        $inRule = Get-NetFirewallRule -DisplayName $inboundRule -ErrorAction SilentlyContinue
        if ($inRule) { Remove-NetFirewallRule -DisplayName $inboundRule }
        
        if ($outRule -or $inRule) {
            [System.Windows.Forms.MessageBox]::Show("已允许 $ruleName 的网络连接！", "操作成功", [System.Windows.Forms.MessageBoxButtons]::OK, [System.Windows.Forms.MessageBoxIcon]::Information)
        } else {
            [System.Windows.Forms.MessageBox]::Show("未找到名为 $ruleName 的阻止规则！", "提示", [System.Windows.Forms.MessageBoxButtons]::OK, [System.Windows.Forms.MessageBoxIcon]::Information)
        }
        
        # 刷新列表
        Update-BlockedList
        
        # 清空输入框
        $ruleNameTextBox.Text = ""
    }
    catch {
        [System.Windows.Forms.MessageBox]::Show("操作失败：$($_.Exception.Message)", "错误", [System.Windows.Forms.MessageBoxButtons]::OK, [System.Windows.Forms.MessageBoxIcon]::Error)
    }
})
$blockGroup.Controls.Add($allowButton)

# 分组框 - 已阻止的程序列表
$listGroup = New-Object System.Windows.Forms.GroupBox
$listGroup.Location = New-Object System.Drawing.Point(20, 220)
$listGroup.Size = New-Object System.Drawing.Size(550, 200)
$listGroup.Text = "已阻止联网的程序"
$form.Controls.Add($listGroup)

# 列表视图
$listView = New-Object System.Windows.Forms.ListView
$listView.Location = New-Object System.Drawing.Point(20, 30)
$listView.Size = New-Object System.Drawing.Size(510, 130)
$listView.View = "Details"
$listView.FullRowSelect = $true
$listView.GridLines = $true

# 添加列
$listView.Columns.Add("规则名称", 120)
$listView.Columns.Add("程序路径", 350)
$listView.Columns.Add("规则数", 60)

$listGroup.Controls.Add($listView)

# 刷新按钮
$refreshButton = New-Object System.Windows.Forms.Button
$refreshButton.Location = New-Object System.Drawing.Point(20, 170)
$refreshButton.Size = New-Object System.Drawing.Size(80, 25)
$refreshButton.Text = "刷新列表"
$refreshButton.Add_Click({ Update-BlockedList })
$listGroup.Controls.Add($refreshButton)

# 移除选中按钮
$removeButton = New-Object System.Windows.Forms.Button
$removeButton.Location = New-Object System.Drawing.Point(110, 170)
$removeButton.Size = New-Object System.Drawing.Size(100, 25)
$removeButton.Text = "移除选中项"
$removeButton.BackColor = "Orange"
$removeButton.Add_Click({
    if ($listView.SelectedItems.Count -eq 0) {
        [System.Windows.Forms.MessageBox]::Show("请先选择要移除的项目！", "提示", [System.Windows.Forms.MessageBoxButtons]::OK, [System.Windows.Forms.MessageBoxIcon]::Information)
        return
    }
    
    $selectedItem = $listView.SelectedItems[0]
    $ruleName = $selectedItem.Text
    
    $result = [System.Windows.Forms.MessageBox]::Show("确定要移除 $ruleName 的阻止规则吗？", "确认操作", [System.Windows.Forms.MessageBoxButtons]::YesNo, [System.Windows.Forms.MessageBoxIcon]::Question)
    
    if ($result -eq [System.Windows.Forms.DialogResult]::Yes) {
        try {
            $outboundRule = "Block_$ruleName" + "_Outbound"
            $inboundRule = "Block_$ruleName" + "_Inbound"
            
            $outRule = Get-NetFirewallRule -DisplayName $outboundRule -ErrorAction SilentlyContinue
            if ($outRule) { Remove-NetFirewallRule -DisplayName $outboundRule }
            
            $inRule = Get-NetFirewallRule -DisplayName $inboundRule -ErrorAction SilentlyContinue
            if ($inRule) { Remove-NetFirewallRule -DisplayName $inboundRule }
            
            [System.Windows.Forms.MessageBox]::Show("已成功移除 $ruleName 的阻止规则！", "操作成功", [System.Windows.Forms.MessageBoxButtons]::OK, [System.Windows.Forms.MessageBoxIcon]::Information)
            Update-BlockedList
        }
        catch {
            [System.Windows.Forms.MessageBox]::Show("移除失败：$($_.Exception.Message)", "错误", [System.Windows.Forms.MessageBoxButtons]::OK, [System.Windows.Forms.MessageBoxIcon]::Error)
        }
    }
})
$listGroup.Controls.Add($removeButton)

# 更新阻止列表的函数
function Update-BlockedList {
    $listView.Items.Clear()
    
    try {
        $rules = Get-NetFirewallRule | Where-Object { $_.DisplayName -like "Block_*" }
        $groupedRules = $rules | Group-Object { ($_.DisplayName -split "_")[1] }
        
        foreach ($group in $groupedRules) {
            $programName = $group.Name
            $ruleCount = $group.Count
            
            # 获取程序路径
            $sampleRule = $group.Group[0]
            $programPath = (Get-NetFirewallApplicationFilter -AssociatedNetFirewallRule $sampleRule).Program
            
            $item = New-Object System.Windows.Forms.ListViewItem($programName)
            $item.SubItems.Add($programPath)
            $item.SubItems.Add($ruleCount.ToString())
            
            $listView.Items.Add($item)
        }
    }
    catch {
        [System.Windows.Forms.MessageBox]::Show("刷新列表时出错：$($_.Exception.Message)", "错误", [System.Windows.Forms.MessageBoxButtons]::OK, [System.Windows.Forms.MessageBoxIcon]::Error)
    }
}

# 关于按钮
$aboutButton = New-Object System.Windows.Forms.Button
$aboutButton.Location = New-Object System.Drawing.Point(490, 430)
$aboutButton.Size = New-Object System.Drawing.Size(80, 25)
$aboutButton.Text = "关于"
$aboutButton.Add_Click({
    $aboutText = @"
Windows 11 程序联网管理工具

功能：
• 阻止指定程序的网络连接
• 恢复程序的网络连接
• 管理防火墙规则

使用说明：
1. 选择要阻止的程序exe文件
2. 输入规则名称（用于标识）
3. 点击"阻止联网"按钮
4. 可随时通过"允许联网"恢复

注意：需要管理员权限运行
"@
    [System.Windows.Forms.MessageBox]::Show($aboutText, "关于", [System.Windows.Forms.MessageBoxButtons]::OK, [System.Windows.Forms.MessageBoxIcon]::Information)
})
$form.Controls.Add($aboutButton)

# 初始化列表
Update-BlockedList

# 显示窗口
$form.ShowDialog()