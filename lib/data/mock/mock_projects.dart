import '../models/project.dart';

/// Generate mock projects for dashboard
/// Exactly matches the requirements:
/// - Open: 1,0,2,0,2,1 (total 6)
/// - Live (all Fresh): 0,2,1,2,0,0 (total 5)
/// - Successful: 0,3,1,1,0,0 (5)
/// - Unsuccessful: 0,1,0,1,3,0 (5)
/// - Post Tender Revision: 0,1,2,1,1,0 (5)
/// - On Hold: 0,2,1,0,2,0 (5)
/// - RFQ: 1 project with no size, plus Open type Significant 2, Live type Medium 2 (5 total)
class MockProjects {
  static List<Project> generate() {
    final now = DateTime.now();
    final projects = <Project>[];
    int counter = 1;

    // Helper to create a project
    Project createProject({
      required ProjectStatus status,
      required ProjectSize? size,
      LiveStage? liveStage,
    }) {
      final id = 'PW26${counter.toString().padLeft(3, '0')}-A';
      counter++;

      return Project(
        id: id,
        name: 'Project $id',
        source: 'E1',
        status: status,
        liveStage: liveStage,
        tenderers: ['ADCO Constructions', 'Kane Constructions'],
        category: 'CC2',
        department: 'Commercial',
        estimator: 'admin',
        dueOn: now.add(const Duration(days: 30)),
        assignedOn: now.subtract(const Duration(days: 5)),
        scope: 'Steel construction work for commercial building',
        contacts: ['contact@example.com', '0412345678'],
        comments: 'Standard project',
        state: 'NSW',
        address: '123 George St, Sydney NSW 2000',
        latitude: -33.8688,
        longitude: 151.2093,
        distanceKm: 15.5,
        size: size,
        createdAt: now.subtract(const Duration(days: 10)),
      );
    }

    // Open projects: Very Low 1, Medium 2, Significant 2, Bumper 1 (6 total)
    projects.add(
      createProject(status: ProjectStatus.open, size: ProjectSize.veryLow),
    );
    projects.add(
      createProject(status: ProjectStatus.open, size: ProjectSize.medium),
    );
    projects.add(
      createProject(status: ProjectStatus.open, size: ProjectSize.medium),
    );
    projects.add(
      createProject(status: ProjectStatus.open, size: ProjectSize.significant),
    );
    projects.add(
      createProject(status: ProjectStatus.open, size: ProjectSize.significant),
    );
    projects.add(
      createProject(status: ProjectStatus.open, size: ProjectSize.bumper),
    );

    // Live projects (all Fresh stage): Low 2, Medium 1, Large 2 (5 total)
    projects.add(
      createProject(
        status: ProjectStatus.live,
        size: ProjectSize.low,
        liveStage: LiveStage.fresh,
      ),
    );
    projects.add(
      createProject(
        status: ProjectStatus.live,
        size: ProjectSize.low,
        liveStage: LiveStage.fresh,
      ),
    );
    projects.add(
      createProject(
        status: ProjectStatus.live,
        size: ProjectSize.medium,
        liveStage: LiveStage.fresh,
      ),
    );
    projects.add(
      createProject(
        status: ProjectStatus.live,
        size: ProjectSize.large,
        liveStage: LiveStage.fresh,
      ),
    );
    projects.add(
      createProject(
        status: ProjectStatus.live,
        size: ProjectSize.large,
        liveStage: LiveStage.fresh,
      ),
    );

    // Successful: Low 3, Medium 1, Large 1 (5 total)
    projects.add(
      createProject(status: ProjectStatus.successful, size: ProjectSize.low),
    );
    projects.add(
      createProject(status: ProjectStatus.successful, size: ProjectSize.low),
    );
    projects.add(
      createProject(status: ProjectStatus.successful, size: ProjectSize.low),
    );
    projects.add(
      createProject(status: ProjectStatus.successful, size: ProjectSize.medium),
    );
    projects.add(
      createProject(status: ProjectStatus.successful, size: ProjectSize.large),
    );

    // Unsuccessful: Low 1, Large 1, Significant 3 (5 total)
    projects.add(
      createProject(status: ProjectStatus.unsuccessful, size: ProjectSize.low),
    );
    projects.add(
      createProject(
        status: ProjectStatus.unsuccessful,
        size: ProjectSize.large,
      ),
    );
    projects.add(
      createProject(
        status: ProjectStatus.unsuccessful,
        size: ProjectSize.significant,
      ),
    );
    projects.add(
      createProject(
        status: ProjectStatus.unsuccessful,
        size: ProjectSize.significant,
      ),
    );
    projects.add(
      createProject(
        status: ProjectStatus.unsuccessful,
        size: ProjectSize.significant,
      ),
    );

    // Post Tender Revision: Low 1, Medium 2, Large 1, Significant 1 (5 total)
    projects.add(
      createProject(
        status: ProjectStatus.postTenderRevision,
        size: ProjectSize.low,
      ),
    );
    projects.add(
      createProject(
        status: ProjectStatus.postTenderRevision,
        size: ProjectSize.medium,
      ),
    );
    projects.add(
      createProject(
        status: ProjectStatus.postTenderRevision,
        size: ProjectSize.medium,
      ),
    );
    projects.add(
      createProject(
        status: ProjectStatus.postTenderRevision,
        size: ProjectSize.large,
      ),
    );
    projects.add(
      createProject(
        status: ProjectStatus.postTenderRevision,
        size: ProjectSize.significant,
      ),
    );

    // On Hold: Low 2, Medium 1, Significant 2 (5 total)
    projects.add(
      createProject(status: ProjectStatus.onHold, size: ProjectSize.low),
    );
    projects.add(
      createProject(status: ProjectStatus.onHold, size: ProjectSize.low),
    );
    projects.add(
      createProject(status: ProjectStatus.onHold, size: ProjectSize.medium),
    );
    projects.add(
      createProject(
        status: ProjectStatus.onHold,
        size: ProjectSize.significant,
      ),
    );
    projects.add(
      createProject(
        status: ProjectStatus.onHold,
        size: ProjectSize.significant,
      ),
    );

    // RFQ / Under Process: 1 with no size, 2 "Open type" Significant, 2 "Live type" Medium (5 total)
    // Note: The requirement mentions Open/Live "types" within RFQ status
    // We'll interpret this as RFQ projects with different characteristics
    projects.add(
      createProject(status: ProjectStatus.rfq, size: null),
    ); // No size
    projects.add(
      createProject(status: ProjectStatus.rfq, size: ProjectSize.significant),
    ); // "Open type"
    projects.add(
      createProject(status: ProjectStatus.rfq, size: ProjectSize.significant),
    );
    projects.add(
      createProject(status: ProjectStatus.rfq, size: ProjectSize.medium),
    ); // "Live type"
    projects.add(
      createProject(status: ProjectStatus.rfq, size: ProjectSize.medium),
    );

    return projects;
  }

  /// Seed mock projects to repository on first run
  /// DISABLED: Dashboard now starts empty per requirements
  static Future<void> seedIfNeeded(dynamic projectRepository) async {
    // Mock data disabled - dashboard starts empty
    return;
  }
}
