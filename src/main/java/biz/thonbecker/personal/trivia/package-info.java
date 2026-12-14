/**
 * Trivia Quiz Module
 *
 * This module provides Dave Ramsey Financial Peace University trivia quiz functionality.
 *
 * <h2>Public API</h2>
 * Other modules should interact with this module ONLY through:
 * <ul>
 *   <li>{@link biz.thonbecker.personal.trivia.platform.TriviaService} - Main service implementation</li>
 *   <li>{@link biz.thonbecker.personal.trivia.domain} - Internal domain model types used by the module</li>
 *   <li>{@link biz.thonbecker.personal.trivia.api} - Public DTOs and events (QuizState, QuizResult, etc.)</li>
 * </ul>
 *
 * <h2>Internal Implementation</h2>
 * The {@code infrastructure} package contains implementation details and should NOT be accessed
 * directly by other modules. It includes:
 * <ul>
 *   <li>Persistence layer (entities, repositories)</li>
 *   <li>Service implementations</li>
 *   <li>Question generation logic</li>
 * </ul>
 *
 * <h2>Module Dependencies</h2>
 * This module depends on:
 * <ul>
 *   <li>shared - Common utilities and configuration</li>
 * </ul>
 *
 * @since 1.0
 */
@org.springframework.modulith.ApplicationModule(
        displayName = "Trivia Quiz",
        allowedDependencies = {})
@org.jspecify.annotations.NullMarked
package biz.thonbecker.personal.trivia;
