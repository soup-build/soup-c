// <copyright file="msvc-compiler-unit-tests.wren" company="Soup">
// Copyright (c) Soup. All rights reserved.
// </copyright>

import "soup|build-utils:./path" for Path
import "soup|build-utils:./build-operation" for BuildOperation
import "soup|c-compiler:./approved-operation" for ApprovedOperation
import "../../test/assert" for Assert
import "../msvc/msvc-compiler" for MSVCCompiler
import "../core/link-arguments" for LinkArguments, LinkTarget
import "../core/compile-arguments" for LanguageStandard, OptimizationLevel,  SharedCompileArguments, ResourceCompileArguments, TranslationUnitCompileArguments

class MSVCCompilerUnitTests {
	construct new() {
	}

	RunTests() {
		System.print("MSVCCompilerUnitTests.Initialize()")
		this.Initialize()
		System.print("MSVCCompilerUnitTests.Compile_Simple()")
		this.Compile_Simple()
		System.print("MSVCCompilerUnitTests.Compile_Resource()")
		this.Compile_Resource()
		System.print("MSVCCompilerUnitTests.LinkStaticLibrary_Simple()")
		this.LinkStaticLibrary_Simple()
		System.print("MSVCCompilerUnitTests.LinkExecutable_Simple()")
		this.LinkExecutable_Simple()
		System.print("MSVCCompilerUnitTests.LinkWindowsApplication_Simple()")
		this.LinkWindowsApplication_Simple()
		System.print("MSVCCompilerUnitTests.GetApprovedProcesses()")
		this.GetApprovedProcesses()
		System.print("MSVCCompilerUnitTests.Compile_OnlyCompilerIsApproved()")
		this.Compile_OnlyCompilerIsApproved()
		System.print("MSVCCompilerUnitTests.Link_OnlyLinkerIsApproved()")
		this.Link_OnlyLinkerIsApproved()
	}

	// [Fact]
	Initialize() {
		var uut = MSVCCompiler.new(
			Path.new("C:/bin/mock.cl.exe"),
			Path.new("C:/bin/mock.link.exe"),
			Path.new("C:/bin/mock.lib.exe"),
			Path.new("C:/bin/mock.rc.exe"),
			Path.new("C:/bin/mock.ml.exe"))
		Assert.Equal("MSVC", uut.Name)
		Assert.Equal("obj", uut.ObjectFileExtension)
		Assert.Equal(Path.new("Test.lib"), uut.CreateStaticLibraryFileName("Test"))
		Assert.Equal("dll", uut.DynamicLibraryFileExtension)
		Assert.Equal("res", uut.ResourceFileExtension)
	}

	// [Fact]
	Compile_Simple(){
		var uut = MSVCCompiler.new(
			Path.new("C:/bin/mock.cl.exe"),
			Path.new("C:/bin/mock.link.exe"),
			Path.new("C:/bin/mock.lib.exe"),
			Path.new("C:/bin/mock.rc.exe"),
			Path.new("C:/bin/mock.ml.exe"))

		var arguments = SharedCompileArguments.new()
		arguments.Standard = LanguageStandard.C11
		arguments.Optimize = OptimizationLevel.None
		arguments.SourceRootDirectory = Path.new("C:/source/")
		arguments.TargetRootDirectory = Path.new("C:/target/")
		arguments.ObjectDirectory = Path.new("ObjectDir/")

		var translationUnitArguments = TranslationUnitCompileArguments.new()
		translationUnitArguments.SourceFile = Path.new("File.c")
		translationUnitArguments.TargetFile = Path.new("obj/File.obj")

		arguments.TranslationUnits = [
			translationUnitArguments,
		]

		var result = uut.CreateCompileOperations(arguments)

		// Verify result
		var expected = [
			BuildOperation.new(
				"WriteFile [./ObjectDir/SharedCompileArguments.rsp]",
				Path.new("C:/target/"),
				Path.new("./writefile.exe"),
				[
					"./ObjectDir/SharedCompileArguments.rsp",
					"/nologo /FC /permissive- /Zc:__cplusplus /Zc:externConstexpr /Zc:inline /Zc:throwingNew /W4 /std:c11 /Od /X /RTC1 /MT /bigobj /c",
				],
				[],
				[
					Path.new("./ObjectDir/SharedCompileArguments.rsp"),
				]),
			ApprovedOperation.new(
				"./File.c",
				Path.new("C:/source/"),
				Path.new("C:/bin/mock.cl.exe"),
				[
					"@C:/target/ObjectDir/SharedCompileArguments.rsp",
					"./File.c",
					"/Fo\"C:/target/obj/File.obj\"",
				],
				[
					Path.new("File.c"),
					Path.new("C:/target/ObjectDir/SharedCompileArguments.rsp"),
				],
				[
					Path.new("C:/target/obj/File.obj"),
				],
				MSVCCompiler.GetApprovedProcesses("cl.exe")),
		]

		Assert.ListEqual(expected, result)
	}

	// [Fact]
	Compile_Resource() {
		var uut = MSVCCompiler.new(
			Path.new("C:/bin/mock.cl.exe"),
			Path.new("C:/bin/mock.link.exe"),
			Path.new("C:/bin/mock.lib.exe"),
			Path.new("C:/bin/mock.rc.exe"),
			Path.new("C:/bin/mock.ml.exe"))

		var arguments = SharedCompileArguments.new()
		arguments.Standard = LanguageStandard.C11
		arguments.Optimize = OptimizationLevel.None
		arguments.SourceRootDirectory = Path.new("C:/source/")
		arguments.TargetRootDirectory = Path.new("C:/target/")
		arguments.ObjectDirectory = Path.new("ObjectDir/")
		arguments.IncludeDirectories = [
			Path.new("Includes"),
		]
		arguments.PreprocessorDefinitions = [
			"DEBUG"
		]
		arguments.ResourceFile = ResourceCompileArguments.new(
			Path.new("Resources.rc"),
			Path.new("obj/Resources.res"))

		var result = uut.CreateCompileOperations(arguments)

		// Verify result
		var expected = [
			BuildOperation.new(
				"WriteFile [./ObjectDir/SharedCompileArguments.rsp]",
				Path.new("C:/target/"),
				Path.new("./writefile.exe"),
				[
					"./ObjectDir/SharedCompileArguments.rsp",
					"/nologo /FC /permissive- /Zc:__cplusplus /Zc:externConstexpr /Zc:inline /Zc:throwingNew /W4 /std:c11 /Od /I\"./Includes\" /DDEBUG /X /RTC1 /MT /bigobj /c",
				],
				[],
				[
					Path.new("./ObjectDir/SharedCompileArguments.rsp"),
				]),
			BuildOperation.new(
				"./Resources.rc",
				Path.new("C:/source/"),
				Path.new("C:/bin/mock.rc.exe"),
				[
					"/nologo",
					"/D_UNICODE",
					"/DUNICODE",
					"/l\"0x0409\"",
					"/I\"./Includes\"",
					"/Fo\"C:/target/obj/Resources.res\"",
					"./Resources.rc",
				],
				[
					Path.new("Resources.rc"),
					Path.new("C:/target/fake_file"),
				],
				[
					Path.new("C:/target/obj/Resources.res"),
				]),
		]

		Assert.ListEqual(expected, result)
	}

	// [Fact]
	LinkStaticLibrary_Simple() {
		var uut = MSVCCompiler.new(
			Path.new("C:/bin/mock.cl.exe"),
			Path.new("C:/bin/mock.link.exe"),
			Path.new("C:/bin/mock.lib.exe"),
			Path.new("C:/bin/mock.rc.exe"),
			Path.new("C:/bin/mock.ml.exe"))

		var arguments = LinkArguments.new()
		arguments.TargetType = LinkTarget.StaticLibrary
		arguments.TargetArchitecture = "x64"
		arguments.TargetFile = Path.new("Library.mock.a")
		arguments.TargetRootDirectory = Path.new("C:/target/")
		arguments.ObjectFiles = [
			Path.new("File.mock.obj"),
		]

		var result = uut.CreateLinkOperation(arguments)

		// Verify result
		var expected = ApprovedOperation.new(
			"./Library.mock.a",
			Path.new("C:/target/"),
			Path.new("C:/bin/mock.lib.exe"),
			[
				"/nologo",
				"/INCREMENTAL:NO",
				"/machine:X64",
				"/out:\"./Library.mock.a\"",
				"./File.mock.obj",
			],
			[
				Path.new("File.mock.obj"),
			],
			[
				Path.new("C:/target/Library.mock.a"),
			],
			[])

		Assert.Equal(expected, result)
	}

	// [Fact]
	LinkExecutable_Simple() {
		var uut = MSVCCompiler.new(
			Path.new("C:/bin/mock.cl.exe"),
			Path.new("C:/bin/mock.link.exe"),
			Path.new("C:/bin/mock.lib.exe"),
			Path.new("C:/bin/mock.rc.exe"),
			Path.new("C:/bin/mock.ml.exe"))

		var arguments = LinkArguments.new()
		arguments.TargetType = LinkTarget.Executable
		arguments.TargetArchitecture = "x64"
		arguments.TargetFile = Path.new("Something.exe")
		arguments.TargetRootDirectory = Path.new("C:/target/")
		arguments.ObjectFiles = [
			Path.new("File.mock.obj"),
		]
		arguments.LibraryFiles = [
			Path.new("Library.mock.a"),
		]

		var result = uut.CreateLinkOperation(arguments)

		// Verify result
		var expected = ApprovedOperation.new(
			"./Something.exe",
			Path.new("C:/target/"),
			Path.new("C:/bin/mock.link.exe"),
			[
				"/nologo",
				"/INCREMENTAL:NO",
				"/subsystem:console",
				"/machine:X64",
				"/out:\"./Something.exe\"",
				"./Library.mock.a",
				"./File.mock.obj",
			],
			[
				Path.new("Library.mock.a"),
				Path.new("File.mock.obj"),
			],
			[
				Path.new("C:/target/Something.exe"),
			],
			MSVCCompiler.GetApprovedProcesses("link.exe"))

		Assert.Equal(expected, result)
	}

	// [Fact]
	LinkWindowsApplication_Simple() {
		var uut = MSVCCompiler.new(
			Path.new("C:/bin/mock.cl.exe"),
			Path.new("C:/bin/mock.link.exe"),
			Path.new("C:/bin/mock.lib.exe"),
			Path.new("C:/bin/mock.rc.exe"),
			Path.new("C:/bin/mock.ml.exe"))

		var arguments = LinkArguments.new()
		arguments.TargetType = LinkTarget.WindowsApplication
		arguments.TargetArchitecture = "x64"
		arguments.TargetFile = Path.new("Something.exe")
		arguments.TargetRootDirectory = Path.new("C:/target/")
		arguments.ObjectFiles = [
			Path.new("File.mock.obj"),
		]
		arguments.LibraryFiles = [
			Path.new("Library.mock.a"),
		]

		var result = uut.CreateLinkOperation(arguments)

		// Verify result
		var expected = ApprovedOperation.new(
			"./Something.exe",
			Path.new("C:/target/"),
			Path.new("C:/bin/mock.link.exe"),
			[
				"/nologo",
				"/INCREMENTAL:NO",
				"/subsystem:windows",
				"/machine:X64",
				"/out:\"./Something.exe\"",
				"./Library.mock.a",
				"./File.mock.obj",
			],
			[
				Path.new("Library.mock.a"),
				Path.new("File.mock.obj"),
			],
			[
				Path.new("C:/target/Something.exe"),
			],
			MSVCCompiler.GetApprovedProcesses("link.exe"))

		Assert.Equal(expected, result)
	}

	// [Fact]
	GetApprovedProcesses() {
		var result = MSVCCompiler.GetApprovedProcesses("cl.exe")

		Assert.Equal(1, result.count)
		Assert.MapEqual(
			{
				"Name": "vctip.exe",
				"Reason": "MSVC cl.exe starts it and exits without waiting for it. Turning off the Visual Studio telemetry setting does not prevent it.",
			},
			result[0])
	}

	// [Fact]
	Compile_OnlyCompilerIsApproved() {
		var uut = MSVCCompiler.new(
			Path.new("C:/bin/mock.cl.exe"),
			Path.new("C:/bin/mock.link.exe"),
			Path.new("C:/bin/mock.lib.exe"),
			Path.new("C:/bin/mock.rc.exe"),
			Path.new("C:/bin/mock.ml.exe"))

		var arguments = SharedCompileArguments.new()
		arguments.Standard = LanguageStandard.C11
		arguments.Optimize = OptimizationLevel.None
		arguments.SourceRootDirectory = Path.new("C:/source/")
		arguments.TargetRootDirectory = Path.new("C:/target/")
		arguments.ObjectDirectory = Path.new("ObjectDir/")
		arguments.ResourceFile = ResourceCompileArguments.new(
			Path.new("Resources.rc"),
			Path.new("obj/Resources.res"))

		var translationUnitArguments = TranslationUnitCompileArguments.new()
		translationUnitArguments.SourceFile = Path.new("File.c")
		translationUnitArguments.TargetFile = Path.new("obj/File.obj")
		arguments.TranslationUnits = [
			translationUnitArguments,
		]

		var assemblyUnitArguments = TranslationUnitCompileArguments.new()
		assemblyUnitArguments.SourceFile = Path.new("File.asm")
		assemblyUnitArguments.TargetFile = Path.new("obj/File.asm.obj")
		arguments.AssemblyUnits = [
			assemblyUnitArguments,
		]

		var result = uut.CreateCompileOperations(arguments)

		Assert.ListEqual(
			[
				"./writefile.exe: ",
				"C:/bin/mock.rc.exe: ",
				"C:/bin/mock.cl.exe: vctip.exe",
				"C:/bin/mock.ml.exe: ",
			],
			result.map {|operation| this.DescribeApproved(operation) }.toList)
	}

	// [Fact]
	Link_OnlyLinkerIsApproved() {
		var uut = MSVCCompiler.new(
			Path.new("C:/bin/mock.cl.exe"),
			Path.new("C:/bin/mock.link.exe"),
			Path.new("C:/bin/mock.lib.exe"),
			Path.new("C:/bin/mock.rc.exe"),
			Path.new("C:/bin/mock.ml.exe"))

		var arguments = LinkArguments.new()
		arguments.TargetArchitecture = "x64"
		arguments.TargetFile = Path.new("Target.out")
		arguments.ImplementationFile = Path.new("Target.lib")
		arguments.TargetRootDirectory = Path.new("C:/target/")
		arguments.ObjectFiles = [
			Path.new("File.mock.obj"),
		]

		var result = []
		for (targetType in [
			LinkTarget.StaticLibrary,
			LinkTarget.DynamicLibrary,
			LinkTarget.Executable,
			LinkTarget.WindowsApplication,
		]) {
			arguments.TargetType = targetType
			result.add(this.DescribeApproved(uut.CreateLinkOperation(arguments)))
		}

		Assert.ListEqual(
			[
				"C:/bin/mock.lib.exe: ",
				"C:/bin/mock.link.exe: vctip.exe",
				"C:/bin/mock.link.exe: vctip.exe",
				"C:/bin/mock.link.exe: vctip.exe",
			],
			result)
	}

	// The equality of a plain build operation does not look at approvals, so check them by name
	DescribeApproved(operation) {
		var names = ApprovedOperation.GetApprovedProcesses(operation).map {|value| value["Name"] }
		return "%(operation.Executable): %(names.join(","))"
	}
}
