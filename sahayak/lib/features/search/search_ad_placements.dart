List<int> searchResultAdInsertions(int workerCount) {
  if (workerCount <= 3) return const [];
  return [
    for (var displayedWorkers = 3;
        displayedWorkers < workerCount;
        displayedWorkers += 3)
      displayedWorkers,
  ];
}
