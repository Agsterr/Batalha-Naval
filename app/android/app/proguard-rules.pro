# AdMob / Play Services: o R8 não pode remover as classes chamadas por reflexão.
-keep class com.google.android.gms.ads.** { *; }
-dontwarn com.google.android.gms.**
