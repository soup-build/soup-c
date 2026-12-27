// <copyright file="build-task-unit-tests.wren" company="Soup">
// Copyright (c) Soup. All rights reserved.
// </copyright>

import "soup-test" for SoupTest, SoupTestOperation
import "../../extension/tasks/build-task" for BuildTask
import "../../compiler/core/build-arguments" for BuildOptimizationLevel, BuildTargetType
import "../../compiler/core/link-arguments" for LinkArguments, LinkTarget
import "../../compiler/core/mock-compiler" for MockCompiler
import "../../compiler/core/compile-arguments" for LanguageStandard, OptimizationLevel, SharedCompileArguments, TranslationUnitCompileArguments
import "soup|build-utils:./path" for Path
import "../../test/assert" for Assert

class BuildTaskUnitTests {
	construct new() {
	}

	RunTests() {
		System.print("BuildTaskUnitTests.Build_WindowsApplication()")
		this.Build_WindowsApplication()
		System.print("BuildTaskUnitTests.Build_Executable()")
		this.Build_Executable()
		System.print("BuildTaskUnitTests.Build_Library_MultipleFiles()")
		this.Build_Library_MultipleFiles()
		System.print("BuildTaskUnitTests.Build_MSVC_ApprovedProcesses()")
		this.Build_MSVC_ApprovedProcesses()
		System.print("BuildTaskUnitTests.Build_OtherCompilers_NoApprovedProcesses()")
		this.Build_OtherCompilers_NoApprovedProcesses()
	}

	Build_WindowsApplication() {
		// Setup the input build state
		SoupTest.initialize()
		var activeState = SoupTest.activeState
		var globalState = SoupTest.globalState

		// Setup build table
		var buildTable = {}
		activeState["Build"] = buildTable
		buildTable["Architecture"] = "x64"
		buildTable["System"] = "Win32"
		buildTable["Compiler"] = "MOCK"
		buildTable["TargetName"] = "Program"
		buildTable["TargetType"] = BuildTargetType.WindowsApplication
		buildTable["LanguageStandard"] = LanguageStandard.C17
		buildTable["SourceRootDirectory"] = "C:/source/"
		buildTable["TargetRootDirectory"] = "C:/target/"
		buildTable["ObjectDirectory"] = "obj/"
		buildTable["BinaryDirectory"] = "bin/"
		buildTable["Source"] = [
			"TestFile.c",
		]

		// Setup dependencies table
		var dependenciesTable = {}
		globalState["Dependencies"] = dependenciesTable
		dependenciesTable["Tool"] = {
			"mwasplund|mkdir": {
				"SharedState": {
					"Build": {
						"RunExecutable": "/TARGET/mkdir.exe"
					}
				}
			}
		}

		// Register the mock compiler
		var compiler = MockCompiler.new()
		BuildTask.registerCompiler("MOCK", Fn.new { |activeState| compiler })

		BuildTask.evaluate()

		// Verify expected logs
		Assert.ListEqual(
			[
				"INFO: Using Compiler: MOCK",
				"INFO: Generate Compile Operation: ./TestFile.c",
				"INFO: CoreLink",
				"INFO: Linking target",
				"INFO: Generate Link Operation: ./bin/Program.exe",
				"INFO: Build Generate Done",
			],
			SoupTest.logs)

		var expectedCompileArguments = SharedCompileArguments.new()
		expectedCompileArguments.Standard = LanguageStandard.C17
		expectedCompileArguments.Optimize = OptimizationLevel.None
		expectedCompileArguments.SourceRootDirectory = Path.new("C:/source/")
		expectedCompileArguments.TargetRootDirectory = Path.new("C:/target/")
		expectedCompileArguments.ObjectDirectory = Path.new("obj/")

		var expectedTranslationUnitArguments = TranslationUnitCompileArguments.new()
		expectedTranslationUnitArguments.SourceFile = Path.new("TestFile.c")
		expectedTranslationUnitArguments.TargetFile = Path.new("obj/TestFile.mock.obj")

		expectedCompileArguments.TranslationUnits = [
			expectedTranslationUnitArguments,
		]

		var expectedLinkArguments = LinkArguments.new()
		expectedLinkArguments.TargetType = LinkTarget.WindowsApplication
		expectedLinkArguments.TargetArchitecture = "x64"
		expectedLinkArguments.TargetFile = Path.new("bin/Program.exe")
		expectedLinkArguments.TargetRootDirectory = Path.new("C:/target/")
		expectedLinkArguments.ObjectFiles = [
			Path.new("obj/TestFile.mock.obj"),
		]

		// Verify expected compiler calls
		Assert.ListEqual(
			[
				expectedCompileArguments,
			],
			compiler.GetCompileRequests())
		Assert.ListEqual(
			[
				expectedLinkArguments,
			],
			compiler.GetLinkRequests())

		// Verify build state
		var expectedBuildOperations = [
			SoupTestOperation.new(
				"MakeDir [./obj/]",
				Path.new("/TARGET/mkdir.exe"),
				[
					"./obj/",
				],
				Path.new("C:/target/"),
				[],
				[
					Path.new("obj/"),
				]),
			SoupTestOperation.new(
				"MakeDir [./bin/]",
				Path.new("/TARGET/mkdir.exe"),
				[
					"./bin/",
				],
				Path.new("C:/target/"),
				[],
				[
					Path.new("bin/"),
				]),
			SoupTestOperation.new(
				"MockCompile: 1",
				Path.new("MockCompiler.exe"),
				[
					"Arguments",
				],
				Path.new("MockWorkingDirectory"),
				[
					Path.new("TestFile.c"),
				],
				[
					Path.new("obj/TestFile.mock.obj"),
				]),
			SoupTestOperation.new(
				"MockLink: 1",
				Path.new("MockLinker.exe"),
				[
					"Arguments",
				],
				Path.new("MockWorkingDirectory"),
				[
					Path.new("InputFile.in"),
				],
				[
					Path.new("OutputFile.out"),
				]),
		]

		Assert.ListEqual(
			expectedBuildOperations,
			SoupTest.operations)

		var expectedSharedState = {
			"Language": "C",
			"Version": "1.0",
			"Build": {
				"RunArguments": [],
				"LinkDependencies": [],
				"RuntimeDependencies": [
					"C:/target/bin/Program.exe",
				],
				"RunExecutable": "C:/target/bin/Program.exe",
				"TargetFile": "C:/target/bin/Program.exe",
			}
		}
		Assert.MapEqual(
			expectedSharedState,
			SoupTest.sharedState)
	}

	Build_Executable() {
		// Setup the input build state
		SoupTest.initialize()
		var activeState = SoupTest.activeState
		var globalState = SoupTest.globalState

		// Setup build table
		var buildTable = {}
		activeState["Build"] = buildTable
		buildTable["Architecture"] = "x64"
		buildTable["System"] = "Unix"
		buildTable["Compiler"] = "MOCK"
		buildTable["TargetName"] = "Program"
		buildTable["TargetType"] = BuildTargetType.Executable
		buildTable["LanguageStandard"] = LanguageStandard.C17
		buildTable["SourceRootDirectory"] = "C:/source/"
		buildTable["TargetRootDirectory"] = "C:/target/"
		buildTable["ObjectDirectory"] = "obj/"
		buildTable["BinaryDirectory"] = "bin/"
		buildTable["Source"] = [
			"TestFile.c",
		]

		// Setup dependencies table
		var dependenciesTable = {}
		globalState["Dependencies"] = dependenciesTable
		dependenciesTable["Tool"] = {
			"mwasplund|mkdir": {
				"SharedState": {
					"Build": {
						"RunExecutable": "/TARGET/mkdir.exe"
					}
				}
			}
		}

		// Register the mock compiler
		var compiler = MockCompiler.new()
		BuildTask.registerCompiler("MOCK", Fn.new { |activeState| compiler })

		BuildTask.evaluate()

		// Verify expected logs
		Assert.ListEqual(
			[
				"INFO: Using Compiler: MOCK",
				"INFO: Generate Compile Operation: ./TestFile.c",
				"INFO: CoreLink",
				"INFO: Linking target",
				"INFO: Generate Link Operation: ./bin/Program",
				"INFO: Build Generate Done",
			],
			SoupTest.logs)

		var expectedCompileArguments = SharedCompileArguments.new()
		expectedCompileArguments.Standard = LanguageStandard.C17
		expectedCompileArguments.Optimize = OptimizationLevel.None
		expectedCompileArguments.SourceRootDirectory = Path.new("C:/source/")
		expectedCompileArguments.TargetRootDirectory = Path.new("C:/target/")
		expectedCompileArguments.ObjectDirectory = Path.new("obj/")

		var expectedTranslationUnitArguments = TranslationUnitCompileArguments.new()
		expectedTranslationUnitArguments.SourceFile = Path.new("TestFile.c")
		expectedTranslationUnitArguments.TargetFile = Path.new("obj/TestFile.mock.obj")

		expectedCompileArguments.TranslationUnits = [
			expectedTranslationUnitArguments,
		]

		var expectedLinkArguments = LinkArguments.new()
		expectedLinkArguments.TargetType = LinkTarget.Executable
		expectedLinkArguments.TargetArchitecture = "x64"
		expectedLinkArguments.TargetFile = Path.new("bin/Program")
		expectedLinkArguments.TargetRootDirectory = Path.new("C:/target/")
		expectedLinkArguments.ObjectFiles = [
			Path.new("obj/TestFile.mock.obj"),
		]

		// Verify expected compiler calls
		Assert.ListEqual(
			[
				expectedCompileArguments,
			],
			compiler.GetCompileRequests())
		Assert.ListEqual(
			[
				expectedLinkArguments,
			],
			compiler.GetLinkRequests())

		// Verify build state
		var expectedBuildOperations = [
			SoupTestOperation.new(
				"MakeDir [./obj/]",
				Path.new("/TARGET/mkdir.exe"),
				[
					"./obj/",
				],
				Path.new("C:/target/"),
				[],
				[
					Path.new("./obj/"),
				]),
			SoupTestOperation.new(
				"MakeDir [./bin/]",
				Path.new("/TARGET/mkdir.exe"),
				[
					"./bin/",
				],
				Path.new("C:/target/"),
				[],
				[
					Path.new("./bin/"),
				]),
			SoupTestOperation.new(
				"MockCompile: 1",
				Path.new("MockCompiler.exe"),
				[
					"Arguments",
				],
				Path.new("MockWorkingDirectory"),
				[
					Path.new("TestFile.c"),
				],
				[
					Path.new("obj/TestFile.mock.obj"),
				]),
			SoupTestOperation.new(
				"MockLink: 1",
				Path.new("MockLinker.exe"),
				[
					"Arguments",
				],
				Path.new("MockWorkingDirectory"),
				[
					Path.new("InputFile.in"),
				],
				[
					Path.new("OutputFile.out"),
				]),
		]

		Assert.ListEqual(
			expectedBuildOperations,
			SoupTest.operations)

		var expectedSharedState = {
			"Language": "C",
			"Version": "1.0",
			"Build": {
				"RunArguments": [],
				"LinkDependencies": [],
				"RuntimeDependencies": [
					"C:/target/bin/Program",
				],
				"RunExecutable": "C:/target/bin/Program",
				"TargetFile": "C:/target/bin/Program",
			}
		}
		Assert.MapEqual(
			expectedSharedState,
			SoupTest.sharedState)
	}

	Build_Library_MultipleFiles() {
		// Setup the input build state
		SoupTest.initialize()
		var activeState = SoupTest.activeState
		var globalState = SoupTest.globalState

		// Setup build table
		var buildTable = {}
		activeState["Build"] = buildTable
		buildTable["Architecture"] = "x64"
		buildTable["System"] = "Win32"
		buildTable["Compiler"] = "MOCK"
		buildTable["TargetName"] = "Library"
		buildTable["TargetType"] = BuildTargetType.StaticLibrary
		buildTable["LanguageStandard"] = LanguageStandard.C17
		buildTable["SourceRootDirectory"] = "C:/source/"
		buildTable["TargetRootDirectory"] = "C:/target/"
		buildTable["ObjectDirectory"] = "obj/"
		buildTable["BinaryDirectory"] = "bin/"
		buildTable["Source"] = [
			"TestFile1.c",
			"TestFile2.c",
			"TestFile3.c",
		]
		buildTable["IncludeDirectories"] = [
			"Folder",
			"AnotherFolder/Sub",
		]
		buildTable["OptimizationLevel"] = BuildOptimizationLevel.None

		// Setup dependencies table
		var dependenciesTable = {}
		globalState["Dependencies"] = dependenciesTable
		dependenciesTable["Tool"] = {
			"mwasplund|mkdir": {
				"SharedState": {
					"Build": {
						"RunExecutable": "/TARGET/mkdir.exe"
					}
				}
			}
		}

		// Register the mock compiler
		var compiler = MockCompiler.new()
		BuildTask.registerCompiler("MOCK", Fn.new { |activeState| compiler })

		BuildTask.evaluate()

		// Verify expected logs
		Assert.ListEqual(
			[
				"INFO: Using Compiler: MOCK",
				"INFO: Generate Compile Operation: ./TestFile1.c",
				"INFO: Generate Compile Operation: ./TestFile2.c",
				"INFO: Generate Compile Operation: ./TestFile3.c",
				"INFO: CoreLink",
				"INFO: Linking target",
				"INFO: Generate Link Operation: ./bin/Library.mock.lib",
				"INFO: Build Generate Done",
			],
			SoupTest.logs)

		// Setup the shared arguments
		var expectedCompileArguments = SharedCompileArguments.new()
		expectedCompileArguments.Standard = LanguageStandard.C17
		expectedCompileArguments.Optimize = OptimizationLevel.None
		expectedCompileArguments.SourceRootDirectory = Path.new("C:/source/")
		expectedCompileArguments.TargetRootDirectory = Path.new("C:/target/")
		expectedCompileArguments.ObjectDirectory = Path.new("obj/")
		expectedCompileArguments.IncludeDirectories = [
			Path.new("Folder"),
			Path.new("AnotherFolder/Sub"),
		]

		expectedCompileArguments.TranslationUnits = [
			TranslationUnitCompileArguments.new(
				Path.new("TestFile1.c"),
				Path.new("obj/TestFile1.mock.obj")),
			TranslationUnitCompileArguments.new(
				Path.new("TestFile2.c"),
				Path.new("obj/TestFile2.mock.obj")),
			TranslationUnitCompileArguments.new(
				Path.new("TestFile3.c"),
				Path.new("obj/TestFile3.mock.obj")),
		]

		var expectedLinkArguments = LinkArguments.new()
		expectedLinkArguments.TargetFile = Path.new("bin/Library.mock.lib")
		expectedLinkArguments.TargetType = LinkTarget.StaticLibrary
		expectedLinkArguments.TargetArchitecture = "x64"
		expectedLinkArguments.TargetRootDirectory = Path.new("C:/target/")
		expectedLinkArguments.ObjectFiles = [
			Path.new("obj/TestFile1.mock.obj"),
			Path.new("obj/TestFile2.mock.obj"),
			Path.new("obj/TestFile3.mock.obj"),
		]
		expectedLinkArguments.LibraryFiles = []

		// Verify expected compiler calls
		Assert.ListEqual(
			[
				expectedCompileArguments,
			],
			compiler.GetCompileRequests())
		Assert.ListEqual(
			[
				expectedLinkArguments,
			],
			compiler.GetLinkRequests())

		// Verify build state
		var expectedBuildOperations = [
			SoupTestOperation.new(
				"MakeDir [./obj/]",
				Path.new("/TARGET/mkdir.exe"),
				[
					"./obj/",
				],
				Path.new("C:/target/"),
				[],
				[
					Path.new("./obj/"),
				]),
			SoupTestOperation.new(
				"MakeDir [./bin/]",
				Path.new("/TARGET/mkdir.exe"),
				[
					"./bin/",
				],
				Path.new("C:/target/"),
				[],
				[
					Path.new("./bin/"),
				]),
			SoupTestOperation.new(
				"MockCompile: 1",
				Path.new("MockCompiler.exe"),
				[
					"Arguments",
				],
				Path.new("MockWorkingDirectory"),
				[
					Path.new("TestFile1.c"),
				],
				[
					Path.new("obj/TestFile1.mock.obj"),
				]),
			SoupTestOperation.new(
				"MockCompile: 1",
				Path.new("MockCompiler.exe"),
				[
					"Arguments",
				],
				Path.new("MockWorkingDirectory"),
				[
					Path.new("TestFile2.c"),
				],
				[
					Path.new("obj/TestFile2.mock.obj"),
				]),
			SoupTestOperation.new(
				"MockCompile: 1",
				Path.new("MockCompiler.exe"),
				[
					"Arguments",
				],
				Path.new("MockWorkingDirectory"),
				[
					Path.new("TestFile3.c"),
				],
				[
					Path.new("obj/TestFile3.mock.obj"),
				]),
			SoupTestOperation.new(
				"MockLink: 1",
				Path.new("MockLinker.exe"),
				[
					"Arguments",
				],
				Path.new("MockWorkingDirectory"),
				[
					Path.new("InputFile.in"),
				],
				[
					Path.new("OutputFile.out"),
				]),
		]

		Assert.ListEqual(
			expectedBuildOperations,
			SoupTest.operations)

		var expectedSharedState = {
			"Language": "C",
			"Version": "1.0",
			"Build": {
				"LinkDependencies": [
					"C:/target/bin/Library.mock.lib",
				],
				"RuntimeDependencies": [],
			}
		}
		Assert.MapEqual(
			expectedSharedState,
			SoupTest.sharedState)
	}

	Build_MSVC_ApprovedProcesses() {
		var tools = {
			"ClToolPath": "C:/bin/cl.exe",
			"LinkToolPath": "C:/bin/link.exe",
			"LibToolPath": "C:/bin/lib.exe",
			"RCToolPath": "C:/bin/rc.exe",
			"MLToolPath": "C:/bin/ml64.exe",
		}

		var compileOperations = [
			"/TARGET/mkdir.exe: ",
			"/TARGET/mkdir.exe: ",
			"./writefile.exe: ",
			"C:/bin/rc.exe: ",
			"C:/bin/cl.exe: vctip.exe",
			"C:/bin/ml64.exe: ",
		]

		Assert.ListEqual(
			compileOperations + [
				"C:/bin/link.exe: vctip.exe",
				"/TARGET/copy.exe: ",
			],
			this.BuildAndDescribeApproved("MSVC", tools, BuildTargetType.Executable))
		Assert.ListEqual(
			compileOperations + [
				"C:/bin/link.exe: vctip.exe",
				"/TARGET/copy.exe: ",
			],
			this.BuildAndDescribeApproved("MSVC", tools, BuildTargetType.DynamicLibrary))
		Assert.ListEqual(
			compileOperations + [
				"C:/bin/lib.exe: ",
			],
			this.BuildAndDescribeApproved("MSVC", tools, BuildTargetType.StaticLibrary))
	}

	Build_OtherCompilers_NoApprovedProcesses() {
		var clang = {
			"Version": "23.0.0",
			"Archiver": "/bin/ar",
			"CCompiler": "/bin/clang",
		}
		var gcc = {
			"CCompiler": "/bin/gcc",
		}

		for (targetType in [
			BuildTargetType.Executable,
			BuildTargetType.DynamicLibrary,
			BuildTargetType.StaticLibrary,
		]) {
			for (result in [
				this.BuildAndDescribeApproved("Clang", clang, targetType),
				this.BuildAndDescribeApproved("GCC", gcc, targetType),
			]) {
				Assert.True(result.count > 3)
				for (value in result) {
					Assert.True(value.endsWith(": "))
				}
			}
		}
	}

	/// <summary>
	/// Build with a real compiler and get the executable and the approved processes that were
	/// registered with Soup for each operation
	/// </summary>
	BuildAndDescribeApproved(compiler, tools, targetType) {
		SoupTest.initialize()
		SoupTest.activeState[compiler] = tools
		SoupTest.activeState["Build"] = {
			"Architecture": "x64",
			"System": "Win32",
			"Compiler": compiler,
			"TargetName": "my-program",
			"TargetType": targetType,
			"LanguageStandard": LanguageStandard.C11,
			"SourceRootDirectory": "C:/source/",
			"TargetRootDirectory": "C:/target/",
			"ObjectDirectory": "obj/",
			"BinaryDirectory": "bin/",
			"Source": [
				"File.c",
			],
			"AssemblySource": [
				"Assembly.asm",
			],
			"RuntimeDependencies": [
				"C:/other/Runtime.dll",
			],
		}

		// Clang does not support resources
		if (compiler == "MSVC") {
			SoupTest.activeState["Build"]["ResourcesFile"] = "Resources.rc"
		}

		SoupTest.globalState["Dependencies"] = {
			"Tool": {
				"mwasplund|copy": {
					"SharedState": { "Build": { "RunExecutable": "/TARGET/copy.exe" } }
				},
				"mwasplund|mkdir": {
					"SharedState": { "Build": { "RunExecutable": "/TARGET/mkdir.exe" } }
				},
			},
		}

		BuildTask.evaluate()

		return SoupTest.operations.map {|operation|
			var names = operation.approvedProcesses.map {|value| value["Name"] }
			return "%(operation.executable): %(names.join(","))"
		}.toList
	}
}
