## 環境構築
### リポジトリ
#### 作成
githubで作成
ローカルにクローン
```shell
pwd
/Users/username/PhpstormProjects

git clone git@github.com:user/repository-name.git
```
### Laravel Sanctum、DB、コンテナ環境
```shell
cd repository-name

# setup_laravel_docker.shを追加後、次のコマンド実行
chmod +x ./setup_laravel_docker.sh && ./setup_laravel_docker.sh

# 次のプロンプトにyes
One new database migration has been published. Would you like to run all pending database migrations? (yes/no) [yes]:
 > yes
 
# コンテナ管理
docker-compose down
docker-compose up -d

# initial commit
git add .
git commit "create laravel project"
```

### DBクライアントの利用
Phpstrom > 右ペイン「データベース」
＋　＞　データソース　＞　MySQL 
ユーザーとパスワード入力（環境変数と同値） ＞　OK
@localhost右の「n個中0個を選択」　＞　スキーマを選択

### フロント
フロントのリポジトリのzipをDL
上記を回答しプロジェクトに配置
上記のディレクトリ名をclientに変更

db.jsonを追加
```client
cho "db.json" >> .gitignore
```
```terminal
npm i
npm run json-server
npm run dev
npm run test
```

## 開発
### API作成
#### 実装
モデル追加
```shell
docker-compose exec server php artisan make:model Todo -m
```
```php
// server/database/migrations/2025_08_06_065336_create_todos_table.php
テーブル定義を追記

// server/app/Models/Todo.php
モデル定義を記述
```
```shell
// コントローラーを追加
docker-compose exec server php artisan make:controller Api/TodoController --api
```
コントローラーに処理を記述
#### テスト
##### Factoryを追加
```shell
docker-compose exec server php artisan make:factory TodoFactory --model=Todo
```
ファクトリーはテストデータをDBに投入するファイル
##### テストファイル追加
```shell
docker-compose exec server php artisan make:test TodoControllerTest
```
##### テスト実行
```shell
docker-compose exec server php artisan test
```
###### PhpStormでの実行
```markdown
PhpStormでのDocker環境設定
PhpStormでDockerコンテナ内のLaravelテストを実行するには、以下の設定が必要です：
1. Docker環境の認識設定
まず、PhpStormにDocker環境を認識させる必要があります：
設定手順：

File → Settings (MacならPhpStorm → Preferences)
Build, Execution, Deployment → Docker
「+」ボタンでDocker設定を追加
Docker daemon接続を設定（通常は自動検出されます）

2. リモートPHPインタープリターの設定
次に、Docker内のPHPをインタープリターとして設定します：
設定手順：

Settings → PHP → CLI Interpreter
「...」ボタンをクリック
「+」→「From Docker, Vagrant, VM, WSL, Remote...」を選択
「Docker Compose」を選択
Configuration files: docker-compose.ymlのパスを指定
Service: server（あなたのコンテナサービス名）
PHP executable: /usr/local/bin/php（コンテナ内のPHPパス）

3. PHPUnit設定の構成
テスト実行環境を設定します：
設定手順：

Settings → PHP → Test Frameworks
「+」→「PHPUnit by Remote Interpreter」
先ほど設定したDocker Interpreterを選択
PHPUnit library: 「Use Composer autoloader」を選択
Path to script: /var/www/html/vendor/autoload.php（プロジェクトパスに応じて調整）
Default configuration file: /var/www/html/phpunit.xml

4. パスマッピングの設定
ローカルのファイルパスとDocker内のパスの対応関係を設定します：
設定手順：

PHP Interpreterの設定画面で「Docker container」タブ
Volume bindings で パスマッピングを確認・設定
例：/your/local/project/path → /var/www/html

実際の設定例
あなたのdocker-compose.ymlの構成に基づいて、以下のような設定になるはずです：
yaml# docker-compose.ymlの例（参考）
services:
  server:
    build: .
    volumes:
      - .:/var/www/html
    working_dir: /var/www/html
この場合の設定値：

Service name: server
Remote project path: /var/www/html
Path mappings: <project root> → /var/www/html

よくある問題と解決策
問題1: "PHP executable not found"
解決策： Docker内のPHPパスを正確に指定する。通常は/usr/local/bin/phpですが、docker-compose exec server which phpで確認できます。
問題2: "Composer autoloader not found"
解決策： Docker内のvendorディレクトリパスを正確に指定する。/var/www/html/vendor/autoload.phpなどが一般的です。
問題3: テストが見つからない
解決策： パスマッピングが正しく設定されているか確認し、LaravelのphpUnit.xmlの場所を正確に指定する。
設定確認の方法
設定が正しく完了したかを確認するには：

Settings → PHP → CLI Interpreterで、Docker interpreterが正常に認識されているか確認
PHPのバージョンが表示されているか確認
Test Frameworksで「Test Runner」をクリックし、PHPUnitが正常に認識されているか確認

設定が完了すると、PhpStorm内でテストファイルを右クリックして「Run Test」を選択することで、Docker環境内でテストが実行されるようになります。
```

##### テストの流れ
Model FactoryでDBにデータを流す
httpリスエスト実行
モデルのリフレッシュ：更新系のみ
期待値作成：単純な場合、アサーション内で実行
アサーション（データ）
アサーション（DB）
##### アサーション
###### httpレスポンスステータス
```php
assertOk
assertCreated
assertNotFound
```
###### レスポンスデータ
```php
assertJsonCount
assertExactJson
assertJsonFragment
```
###### DB
```php
assertDatabaseHas
assertDatabaseMissing
```

#### 参考：ファイルの一括生成

### APIの確認
#### ルーティング
```shell
docker-compose exec server php artisan route:list
```
#### デバッグ
```php
dd($arg); //処理を停止
dump($arg); //処理は止めない
```
##### ログ
```php
Log::info('message:', $arg) // storage/logs/laravel.logに出力

// PHPのページ単位で残していたログは次の記述をミドルウェアにすることでコントローラー毎に記録できる
Log::info('>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>');
        Log::info('UserController::index の処理開始');
        Log::info('セッション情報: ', ['session' => session()->all()]);
        Log::info('現在時刻: ' . now());
        
        Log::info('ユーザーリストの取得を開始します');
        $users = User::all();
        Log::info('取得したユーザー数: ' . $users->count());
        
        if ($users->isEmpty()) {
            Log::info('ユーザーが見つかりませんでした');
        } else {
            Log::info('ユーザーデータ: ', $users->toArray());
        }
        
        Log::info('UserController::index の処理終了');
        Log::info('>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>');
        
        return view('users.index', compact('users'));
```
```shell
クエリのチェック
docker-compose exec server php artisan tinker
テスト用のデータを流した後に記述したORMを貼り付け実行
期待値との一致を確認
```
#### 入力補完
##### 配列のプロパティ
DTO導入して３つのクラスに必要な記述
##### メソッド
Laravel IDE Helperなど

#### メモ
##### マスアサインメントの防止
###### マスアサインメントとは
ユーザーが更新すべきでない項目（id）などを含めて更新すること
###### 防止方法
- Model
更新の取り扱いの指定
ホワイトリスト：fillable
ブラックリスト：guarded
- Request
ホワイトリスト：only
> fillableと指定を合わせる
- FormRequest
ホワイトリスト：rules
> 入力制限は基本的にonlyでなくrulesで行う

ユーザーが更新すべきでない項目（id）などを含めて更新すること

##### APIトークン認証
###### UserモデルにHasApiTokensを追加
###### トークン発行用のルート作成
###### ユーザー作成
テストコードではなく、Tinkerで作成しテスト
```shell
docker-compose exec server php artisan tinker
```
```php
App\Models\User::factory()->create([
    'email' => 'test@example.com',
    'password' => bcrypt('password'),
]);
```
```shell
docker-compose exec server curl -X POST http://127.0.0.1:8000/api/tokens/create

docker-compose exec server curl \
 -H "Authorization: Bearer <取得したtoken>" \
 http://127.0.0.1:8000/api/todos
 
```
##### httpステータスコード
| 状況            | ステータスコード                      | テストアサーション                          | 備考                   |
| ------------- | ----------------------------- | ---------------------------------- | -------------------- |
| 成功            | **200 OK**                    | `$response->assertOk()`            | 通常の成功レスポンス           |
| 新規作成成功        | **201 Created**               | `$response->assertCreated()`       | `POST` でリソース作成       |
| 成功・本文なし       | **204 No Content**            | `$response->assertNoContent()`     | `DELETE` やログアウトでよく使う |
| 未認証（ログインしてない） | **401 Unauthorized**          | `$response->assertUnauthorized()`  | トークン不正や未ログイン         |
| 認可不足（権限がない）   | **403 Forbidden**             | `$response->assertForbidden()`     | 認証済みだがアクセス権なし        |
| リソースなし        | **404 Not Found**             | `$response->assertNotFound()`      | ルート・リソースが存在しない       |
| バリデーションエラー    | **422 Unprocessable Entity**  | `$response->assertUnprocessable()` | FormRequest 失敗時      |
| リダイレクト        | **302 Found**                 | `$response->assertRedirect($url)`  | Webルートでのリダイレクト       |
| サーバーエラー       | **500 Internal Server Error** | （専用なし → `assertStatus(500)`)       | 例外が未処理のまま出たとき        |


