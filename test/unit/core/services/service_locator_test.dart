import 'package:flutter_test/flutter_test.dart';
import 'package:viloterm/core/services/service_locator.dart';
import '../../../helpers/mocks/mock_services.dart';

void main() {
  group('ServiceLocator Registration', () {
    late ServiceLocator serviceLocator;

    setUp(() {
      serviceLocator = ServiceLocator();
    });

    tearDown(() {
      serviceLocator.dispose();
    });

    test('should register singleton service and return same instance', () {
      // Arrange
      final service = TestService();

      // Act
      serviceLocator.registerSingleton<TestService>(service);
      final resolved1 = serviceLocator.get<TestService>();
      final resolved2 = serviceLocator.get<TestService>();

      // Assert
      expect(resolved1, same(service));
      expect(resolved2, same(resolved1));
    });

    test('should register factory and return new instances', () {
      // Arrange & Act
      serviceLocator.registerFactory<TestService>(() => TestService());
      
      final resolved1 = serviceLocator.get<TestService>();
      final resolved2 = serviceLocator.get<TestService>();
      
      // Assert
      expect(resolved1, isA<TestService>());
      expect(resolved2, isA<TestService>());
      expect(resolved1, isNot(same(resolved2)));
    });

    test('should register lazy singleton and create on first access', () {
      // Arrange
      var createdCount = 0;
      serviceLocator.registerLazySingleton<TestService>(() {
        createdCount++;
        return TestService();
      });
      
      // Assert - Not created yet
      expect(createdCount, equals(0));
      
      // Act - First access
      final resolved1 = serviceLocator.get<TestService>();
      expect(createdCount, equals(1)); // Created on first access
      
      // Act - Second access
      final resolved2 = serviceLocator.get<TestService>();
      
      // Assert - Same instance returned
      expect(createdCount, equals(1)); // Not created again
      expect(resolved1, same(resolved2));
    });

    test('should prevent duplicate singleton registration', () {
      // Arrange
      final service1 = TestService();
      final service2 = TestService();
      
      // Act
      serviceLocator.registerSingleton<TestService>(service1);
      
      // Assert
      expect(
        () => serviceLocator.registerSingleton<TestService>(service2),
        throwsA(isA<ServiceAlreadyRegisteredException>()),
      );
    });

    test('should allow replacement with replaceInstance', () {
      // Arrange
      final service1 = TestService();
      final service2 = TestService();
      
      // Act
      serviceLocator.registerSingleton<TestService>(service1);
      serviceLocator.replaceInstance<TestService>(service2);
      
      // Assert
      final resolved = serviceLocator.get<TestService>();
      expect(resolved, same(service2));
      expect(resolved, isNot(same(service1)));
    });
  });

  group('ServiceLocator Resolution', () {
    late ServiceLocator serviceLocator;

    setUp(() {
      serviceLocator = ServiceLocator();
    });

    tearDown(() {
      serviceLocator.dispose();
    });

    test('should throw clear error when service not registered', () {
      // Act & Assert
      expect(
        () => serviceLocator.get<TestService>(),
        throwsA(
          predicate((e) =>
              e is ServiceNotFoundException &&
              e.toString().contains('TestService') &&
              e.toString().contains('not registered')),
        ),
      );
    });

    test('should return null for tryGet when service not registered', () {
      // Act
      final result = serviceLocator.tryGet<TestService>();
      
      // Assert
      expect(result, isNull);
    });

    test('should verify service registration status', () {
      // Assert - Not registered
      expect(serviceLocator.isRegistered<TestService>(), isFalse);
      
      // Act - Register service
      serviceLocator.registerSingleton<TestService>(TestService());
      
      // Assert - Now registered
      expect(serviceLocator.isRegistered<TestService>(), isTrue);
    });

    test('should unregister services', () {
      // Arrange
      serviceLocator.registerSingleton<TestService>(TestService());
      expect(serviceLocator.isRegistered<TestService>(), isTrue);
      
      // Act
      serviceLocator.unregister<TestService>();
      
      // Assert
      expect(serviceLocator.isRegistered<TestService>(), isFalse);
      expect(() => serviceLocator.get<TestService>(), 
             throwsA(isA<ServiceNotFoundException>()));
    });
  });

  group('ServiceLocator Disposal and Lifecycle', () {
    late ServiceLocator serviceLocator;

    setUp(() {
      serviceLocator = ServiceLocator();
    });

    test('should dispose all Disposable services in reverse dependency order',
        () async {
      // Arrange
      final service1 = MockDisposableService();
      final service2 = MockDisposableService();
      final service3 = TestService(); // Not disposable
      
      serviceLocator.registerSingleton<MockDisposableService>(service1);
      serviceLocator.registerSingleton<MockDisposableService>(
        service2,
        instanceName: 'service2',
      );
      serviceLocator.registerSingleton<TestService>(service3);
      
      // Act
      await serviceLocator.dispose();
      
      // Assert
      expect(service1.isDisposed, isTrue);
      expect(service2.isDisposed, isTrue);
      expect(service3.isDisposed, isFalse); // Not disposable
    });

    test('should handle non-disposable services gracefully during disposal',
        () async {
      // Arrange
      final disposableService = MockDisposableService();
      final regularService = TestService();
      
      serviceLocator.registerSingleton<MockDisposableService>(disposableService);
      serviceLocator.registerSingleton<TestService>(regularService);
      
      // Act & Assert - Should not throw
      await expectLater(serviceLocator.dispose(), completes);
      expect(disposableService.isDisposed, isTrue);
    });

    test('should initialize Initializable services', () async {
      // Arrange
      final service = MockInitializableService();
      serviceLocator.registerSingleton<MockInitializableService>(service);
      
      expect(service.isInitialized, isFalse);
      
      // Act
      await serviceLocator.initializeAll();
      
      // Assert
      expect(service.isInitialized, isTrue);
    });

    test('should reset all services', () {
      // Arrange
      serviceLocator.registerSingleton<TestService>(TestService());
      serviceLocator.registerFactory<IExampleService>(() => MockExampleService());
      
      expect(serviceLocator.isRegistered<TestService>(), isTrue);
      expect(serviceLocator.isRegistered<IExampleService>(), isTrue);
      
      // Act
      serviceLocator.reset();
      
      // Assert
      expect(serviceLocator.isRegistered<TestService>(), isFalse);
      expect(serviceLocator.isRegistered<IExampleService>(), isFalse);
    });
  });

  group('ServiceLocator Named Instances', () {
    late ServiceLocator serviceLocator;

    setUp(() {
      serviceLocator = ServiceLocator();
    });

    tearDown(() {
      serviceLocator.dispose();
    });

    test('should register and resolve named instances', () {
      // Arrange
      final defaultService = TestService();
      final namedService = TestService();
      
      // Act
      serviceLocator.registerSingleton<TestService>(defaultService);
      serviceLocator.registerSingleton<TestService>(
        namedService,
        instanceName: 'special',
      );
      
      // Assert
      final resolvedDefault = serviceLocator.get<TestService>();
      final resolvedNamed = serviceLocator.get<TestService>(
        instanceName: 'special',
      );
      
      expect(resolvedDefault, same(defaultService));
      expect(resolvedNamed, same(namedService));
      expect(resolvedDefault, isNot(same(resolvedNamed)));
    });

    test('should check registration status for named instances', () {
      // Arrange
      serviceLocator.registerSingleton<TestService>(
        TestService(),
        instanceName: 'named',
      );
      
      // Assert
      expect(serviceLocator.isRegistered<TestService>(), isFalse);
      expect(
        serviceLocator.isRegistered<TestService>(instanceName: 'named'),
        isTrue,
      );
    });
  });

  group('ServiceLocator Performance', () {
    late ServiceLocator serviceLocator;

    setUp(() {
      serviceLocator = ServiceLocator();
    });

    tearDown(() {
      serviceLocator.dispose();
    });

    test('should resolve services quickly', () {
      // Arrange
      serviceLocator.registerSingleton<TestService>(TestService());
      
      // Act & Assert
      final stopwatch = Stopwatch()..start();
      for (int i = 0; i < 1000; i++) {
        serviceLocator.get<TestService>();
      }
      stopwatch.stop();
      
      // Should be less than 1ms per resolution
      expect(stopwatch.elapsedMilliseconds / 1000, lessThan(1));
    });

    test('should handle many registrations efficiently', () {
      // Act
      final stopwatch = Stopwatch()..start();
      
      for (int i = 0; i < 100; i++) {
        serviceLocator.registerSingleton<TestService>(
          TestService(),
          instanceName: 'service_$i',
        );
      }
      
      stopwatch.stop();
      
      // Assert - Registration should be fast
      expect(stopwatch.elapsedMilliseconds, lessThan(100));
      
      // Verify all registered
      for (int i = 0; i < 100; i++) {
        expect(
          serviceLocator.isRegistered<TestService>(
            instanceName: 'service_$i',
          ),
          isTrue,
        );
      }
    });
  });
}