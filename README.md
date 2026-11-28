
# 💜 Meus Lembretes

![Flutter](https://img.shields.io/badge/Flutter-02569B?logo=flutter)
![Dart](https://img.shields.io/badge/Dart-0175C2?logo=dart)
![SQLite](https://img.shields.io/badge/SQLite-003B57?logo=sqlite)
![Android](https://img.shields.io/badge/Android-3DDC84?logo=android)
![Versão](https://img.shields.io/badge/Versão-1.0.0-purple)

## 📖 Sobre o projeto

O Meus Lembretes é um aplicativo mobile desenvolvido como Trabalho de Conclusão de Curso (TCC) de Sistemas de Informação do UDF Centro Universitário, em 2026.

O projeto tem como objetivo disponibilizar um ambiente de acesso restrito para o registro de relatos pessoais, permitindo o armazenamento local de textos, fotos e vídeos, com autenticação nativa do dispositivo.

## ✨ Funcionalidades

- Autenticação biométrica ou por credencial do dispositivo.
- Bloqueio manual e automático.
- Cadastro, listagem, edição e exclusão de relatos.
- Registro de título, conteúdo, data e horário.
- Anexação de fotos e vídeos da galeria.
- Visualização, substituição e remoção de mídias.
- Persistência local dos dados.
- Interface intuitiva baseada no Material Design 3.

## 🛠️ Tecnologias utilizadas

| Tecnologia | Finalidade |
|---|---|
| Flutter | Desenvolvimento mobile |
| Dart | Linguagem de programação |
| SQLite | Banco de dados local |
| Sqflite | Comunicação com o banco de dados |
| Local Auth | Autenticação nativa |
| Image Picker | Seleção de fotos e vídeos |
| Path Provider | Armazenamento local de arquivos |
| Video Player | Reprodução de vídeos |
| Figma | Prototipação de interfaces |
| Git e GitHub | Controle de versionamento |
| VS Code | Desenvolvimento do código |
| Android Studio | Ambiente de desenvolvimento e emulação Android |

## 📂 Estrutura do projeto

```text
lib/
├── database/
│   └── database_helper.dart
├── models/
│   └── relato.dart
├── services/
│   └── autenticacao_service.dart
├── main.dart
├── tema.dart
├── tela_bloqueio.dart
├── tela_notas.dart
├── formulario_relato.dart
└── visualizador_midia.dart
```

## 🏗️ Arquitetura do sistema

O aplicativo possui uma arquitetura modular, com separação entre interface, modelo de dados, serviços de autenticação e persistência.

O armazenamento é realizado localmente por meio do SQLite e do sistema de arquivos do dispositivo, sem necessidade de um servidor externo.

## 📲 Instalação

A versão 1.0.0 está disponível para dispositivos Android.

[Baixar Meus Lembretes v1.0.0](https://github.com/raquelcaetanosf-eng/App_Meus_Lembretes/releases/download/v1.0.0/app-release.apk)

1. Baixe o arquivo APK.
2. Autorize a instalação pela fonte utilizada, caso solicitado.
3. Instale o aplicativo.
4. Abra e realize a autenticação.

## 💻 Executando o projeto

Pré-requisitos:

- Flutter SDK
- Dart SDK
- Android SDK
- Git

## 🔐 Privacidade

O aplicativo utiliza autenticação nativa para restringir o acesso aos relatos e mantém os dados no armazenamento local do dispositivo.

A versão atual possui finalidade acadêmica e não representa uma solução de segurança certificada.

## 👩‍💻 Desenvolvedoras

- **Raquel Caetano Nascimento** — Desenvolvimento back-end.
- **Andressa Cristyna Araújo Gomes** — Desenvolvimento front-end.

A integração do sistema foi realizada em colaboração pelas desenvolvedoras.

## 🎓 Informações acadêmicas

- Instituição: UDF Centro Universitário
- Curso: Sistemas de Informação
- Projeto: Trabalho de Conclusão de Curso
- Ano: 2026

## 📌 Status do projeto

- [x] Prototipação das interfaces
- [x] Desenvolvimento front-end
- [x] Desenvolvimento back-end
- [x] Integração do sistema
- [x] Compilação do aplicativo
- [x] Execução em dispositivo Android físico
- [x] Publicação da versão 1.0.0

---

Desenvolvido como projeto acadêmico de conclusão de curso.
