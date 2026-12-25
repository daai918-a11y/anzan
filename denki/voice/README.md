# 電気の基礎クイズの声のファイルを作る

まず、Macで「VOICEPEAK一括」フォルダの中に「denki」フォルダを作り、このフォルダの2つのファイル(make_denki_voice.sh と denki_voice_texts.tsv)を入れます。

次に、ターミナルで次の1行を実行します。

    cd ~/VOICEPEAK一括/denki && bash make_denki_voice.sh

350本の声を作り、最後に denki_voice.json という1つのファイルにまとめます。途中で止まっても、同じ1行をもう一度実行すれば続きから作ります。ナレーターは初回にランダムで選び、次からも同じ人で続けます。

最後に、denki_voice.json をiPhoneに送り(AirDropなど)、クイズの「声のファイルを読み込む」で選びます。

計算ドリルは数字が毎回変わるので、声のファイルはつかず、内蔵音声で読みます。問題を足したり直したりしたときは、denki_voice_texts.tsv も作り直します。
