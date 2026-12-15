import '../../../../core/error/guard.dart';
import '../../../../core/error/result.dart';
import '../../../../core/services/logger_service.dart';
import '../../domain/entities/category.dart';
import '../../domain/entities/category_summary.dart';
import '../../domain/repositories/category_repository.dart';
import '../datasources/category_local_data_source.dart';

class CategoryRepositoryImpl implements CategoryRepository {
  const CategoryRepositoryImpl(this._source, this._logger);

  final CategoryLocalDataSource _source;
  final LoggerService _logger;

  @override
  Future<Result<List<Category>>> getCategories() =>
      guard(_source.getCategories, logger: _logger);

  @override
  Future<Result<List<CategorySummary>>> getCategorySummaries() =>
      guard(_source.getCategorySummaries, logger: _logger);
}
