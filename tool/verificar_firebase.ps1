# Verifica o projeto Firebase real com uma conta descartavel.
# Nao imprime a chave publica, a senha nem os tokens da conta de teste.
$ErrorActionPreference = 'Stop'

$configPath = Join-Path $PSScriptRoot '../android/app/google-services.json'
$config = Get-Content -LiteralPath $configPath -Raw | ConvertFrom-Json
$apiKey = $config.client[0].api_key[0].current_key
$projectId = $config.project_info.project_id
$email = 'codex-test-' + [guid]::NewGuid().ToString('N') + '@example.com'
$password = [Convert]::ToBase64String(
    [Security.Cryptography.RandomNumberGenerator]::GetBytes(24)
)
$signup = $null
$passed = $false
$removed = $false

try {
    $credentials = @{
        email = $email
        password = $password
        returnSecureToken = $true
    } | ConvertTo-Json -Compress

    $signup = Invoke-RestMethod -Method Post `
        -Uri "https://identitytoolkit.googleapis.com/v1/accounts:signUp?key=$apiKey" `
        -ContentType 'application/json' -Body $credentials
    $signin = Invoke-RestMethod -Method Post `
        -Uri "https://identitytoolkit.googleapis.com/v1/accounts:signInWithPassword?key=$apiKey" `
        -ContentType 'application/json' -Body $credentials
    if ($signup.localId -ne $signin.localId) {
        throw 'O login retornou outro usuario.'
    }

    $resetBody = @{
        requestType = 'PASSWORD_RESET'
        email = $email
    } | ConvertTo-Json -Compress
    $reset = Invoke-RestMethod -Method Post `
        -Uri "https://identitytoolkit.googleapis.com/v1/accounts:sendOobCode?key=$apiKey" `
        -Headers @{ 'X-Firebase-Locale' = 'pt-BR' } `
        -ContentType 'application/json' -Body $resetBody
    if ($reset.email -ne $email) {
        throw 'A recuperacao de senha retornou outro e-mail.'
    }

    $base = "https://firestore.googleapis.com/v1/projects/$projectId/databases/(default)/documents/perfis"
    $headers = @{ Authorization = "Bearer $($signup.idToken)" }
    $own = Invoke-WebRequest -Uri "$base/$($signup.localId)" `
        -Headers $headers -SkipHttpErrorCheck
    $other = Invoke-WebRequest -Uri "$base/outro-usuario-inexistente" `
        -Headers $headers -SkipHttpErrorCheck

    $adminProfile = @{
        fields = @{
            nome = @{ stringValue = 'Teste' }
            telefone = @{ stringValue = '' }
            email = @{ stringValue = $email }
            papel = @{ stringValue = 'administrador' }
            criadoEm = @{ timestampValue = [DateTime]::UtcNow.ToString('o') }
        }
    } | ConvertTo-Json -Depth 8 -Compress
    $admin = Invoke-WebRequest -Method Patch `
        -Uri "$base/$($signup.localId)?currentDocument.exists=false" `
        -Headers $headers -ContentType 'application/json' `
        -Body $adminProfile -SkipHttpErrorCheck

    if ([int]$own.StatusCode -ne 404 -or
        [int]$other.StatusCode -ne 403 -or
        [int]$admin.StatusCode -ne 403) {
        throw 'As regras do Firestore nao deram as respostas esperadas.'
    }
    $passed = $true
} catch {
    Write-Warning ('Verificacao Firebase falhou: ' + $_.Exception.Message)
} finally {
    if ($null -ne $signup) {
        try {
            $deleteBody = @{ idToken = $signup.idToken } | ConvertTo-Json -Compress
            Invoke-RestMethod -Method Post `
                -Uri "https://identitytoolkit.googleapis.com/v1/accounts:delete?key=$apiKey" `
                -ContentType 'application/json' -Body $deleteBody | Out-Null
            $removed = $true
        } catch {
            Write-Warning "A conta descartavel $email deve ser removida manualmente."
        }
    }
}

if (-not $passed -or -not $removed) {
    throw 'Verificacao Firebase incompleta.'
}
Write-Output 'Firebase Auth: cadastro, login e envio de recuperacao OK.'
Write-Output 'Firestore: isolamento de perfis e bloqueio de administrador OK.'
Write-Output 'Conta descartavel removida.'
