import com.android.build.api.dsl.LibraryExtension
import org.gradle.api.tasks.compile.JavaCompile
import org.jetbrains.kotlin.gradle.dsl.JvmTarget
import org.jetbrains.kotlin.gradle.tasks.KotlinCompile

allprojects {
    repositories {
        google()
        mavenCentral()
    }
}

val newBuildDir: Directory =
    rootProject.layout.buildDirectory
        .dir("../../build")
        .get()
rootProject.layout.buildDirectory.value(newBuildDir)

subprojects {
    val newSubprojectBuildDir: Directory = newBuildDir.dir(project.name)
    project.layout.buildDirectory.value(newSubprojectBuildDir)
}
subprojects {
    project.evaluationDependsOn(":app")
}

// Ajustes de SDK: file_picker / flutter_plugin_android_lifecycle exigen
// AAR metadata con API 34+ y dynamic_color / device_info_plus declaran 31.
//
// No basta con fijar compileSdk al aplicarse el plugin: el propio script del
// módulo lo sobreescribe después (p. ej. dynamic_color pone 31 y falla
// checkDebugAarMetadata con androidx.appcompat que exige 32+). Se registra un
// afterEvaluate desde gradle.beforeProject, que corre ANTES de que el módulo
// (y AGP) se evalúen, de modo que la acción queda registrada la PRIMERA: al
// terminar la evaluación del módulo se escribe compileSdk=36 y solo después
// AGP lee el DSL en su propio afterEvaluate.
gradle.beforeProject {
    afterEvaluate {
        if (plugins.hasPlugin("com.android.library")) {
            extensions.configure<LibraryExtension> { compileSdk = 36 }
        }
    }
}

// Kotlin desintegrado (android.builtInKotlin=false): cada módulo declara su
// propio Java (home_widget y health a 11, dynamic_color a 1.8) mientras KGP
// asume 17, y de ahí el error:
//   "Inconsistent JVM-target compatibility detected for tasks
//    compileDebugJavaWithJavac (X) and compileDebugKotlin (17)".
//
// IMPORTANTE:
// - No se puede escribir en sourceCompatibility aquí: AGP ya lo finalizó y
//   aborta con "sourceCompatibility has been finalized".
// - registrarse con subprojects { } en la evaluación del raíz no basta: esas
//   acciones se ejecutan ANTES que las del módulo y el módulo gana.
// Gradle.projectsEvaluated se dispara cuando YA se han evaluado todos los
// proyectos (y sus afterEvaluate), así que aquí alineamos el jvmTarget de
// Kotlin AL Java que cada módulo declaró, y las acciones se registran las
// últimas y se imponen en la configuración perezosa de las tareas.
gradle.projectsEvaluated {
    subprojects {
        val declaredJava =
            extensions.findByType(LibraryExtension::class.java)
                ?.compileOptions?.sourceCompatibility
                ?: JavaVersion.VERSION_17
        val jvmTarget = JvmTarget.fromTarget(declaredJava.toString())

        tasks.withType<KotlinCompile>().configureEach {
            compilerOptions.jvmTarget.set(jvmTarget)
        }
    }
}

// device_info_plus 13.x (dependencia transitiva de `health`) solo aplica el
// plugin de Kotlin cuando AGP es menor que 9, porque da por hecho el Kotlin
// integrado. Con builtInKotlin=false sus clases Kotlin nunca llegaban al
// classpath y GeneratedPluginRegistrant no compilaba:
//   error: cannot find symbol DeviceInfoPlusPlugin
// Se aplica el plugin a mano solo en ese módulo.
project(":device_info_plus") {
    plugins.withId("com.android.library") {
        pluginManager.apply("org.jetbrains.kotlin.android")
    }
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
